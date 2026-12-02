# Workaround until NumericalEarth.jl#974 ("Wait for the device before a prefetched window is done", Xin Kai Lee,
# approved 25 November 2026) is merged and released: the background task that prefetches a JRA55 window waits for the
# GPU before it ends, so the model never copies a window whose kernels are still running. Without it, the first window
# of a `prefetch = true` series on a GPU had stale halos in its last records (NumericalEarth.jl#973).
# Same code as the PR, applied to NumericalEarth 0.9.2. Remove this file once a release contains #974.

@eval NumericalEarth.DataWrangling begin
    import KernelAbstractions

    # The kernels run on the stream of this task, which waits for them before it ends
    function prefetch!(buffer)
        set!(buffer)
        KernelAbstractions.synchronize(Oceananigans.Architectures.device(architecture(buffer)))
        return nothing
    end

    function PrefetchingBackend(buffer)
        architecture(buffer) isa Distributed && throw(ArgumentError("prefetch = true needs a series on a non-distributed grid"))
        return PrefetchingBackend(buffer.backend.start, buffer.backend.length, buffer.backend.metadata,
                                  buffer, Threads.@spawn prefetch!(buffer))
    end

    function set!(fts::PrefetchingFieldTimeSeries, backend=fts.backend)
        buffer = backend.buffer
        wait(backend.pending)

        if buffer.backend.start != backend.start
            buffer.backend = new_backend(buffer.backend, backend.start, backend.length)
            set!(buffer)
        end

        copyto!(parent(fts.data), parent(buffer.data))

        # The next reload starts at this window's last record
        next_start = time_index(backend, fts.time_indexing, length(fts.times), backend.length)
        buffer.backend = new_backend(buffer.backend, next_start, backend.length)
        fts.backend = PrefetchingBackend(backend.start, backend.length, backend.metadata, buffer, Threads.@spawn prefetch!(buffer))

        return nothing
    end
end
