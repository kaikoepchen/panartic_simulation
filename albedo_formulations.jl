using Oceananigans
using NumericalEarth
using Adapt: Adapt

struct SurfaceTypeAlbedo{FT, HS, TS}
    snow_albedo :: FT
    melting_snow_albedo :: FT
    ice_albedo :: FT
    melting_ice_albedo :: FT
    melting_temperature :: FT
    minimum_snow_depth :: FT
    snow_thickness :: HS
    surface_temperature :: TS
end

"""
albedo values taken from A Large-Scale Numerical Model of Sea Ice (Parkinson and Washington, 1979) and
Data-driven equation discovery of a sea ice albedo parametrisation (Atmojo et al., 2026)

for the surface types of:
    - cold snow
    - melting snow
    - cold bare ice
    - melting bare ice

Surface is snow_covered if snow_thickness ≥ minimum_snow_depth and melting when 
surface_temperature ≥ melting_temperature in (ᵒC). 
"""
function SurfaceTypeAlbedo(snow_thickness, surface_temperature;
                           snow_albedo = 0.81,
                           melting_snow_albedo = 0.77,
                           ice_albedo = 0.70,
                           melting_ice_albedo = 0.68,
                           melting_temperature = 0,
                           minimum_snow_depth = 0.01)

    FT = eltype(snow_thickness.grid) # converts every value to the grids number type

    return SurfaceTypeAlbedo(convert(FT, snow_albedo),
                             convert(FT, melting_snow_albedo),
                             convert(FT, ice_albedo),
                             convert(FT, melting_ice_albedo),
                             convert(FT, melting_temperature),
                             convert(FT, minimum_snow_depth),
                             snow_thickness,
                             surface_temperature)
end

Adapt.@adapt_structure SurfaceTypeAlbedo

Base.summary(α::SurfaceTypeAlbedo{FT}) where FT =
    string("SurfaceTypeAlbedo{$FT}(snow=", α.snow_albedo, ", melting snow=", α.melting_snow_albedo,
           ", ice=", α.ice_albedo, ", melting ice=", α.melting_ice_albedo, ")")

Base.show(io::IO, α::SurfaceTypeAlbedo) = print(io, summary(α))

@inline function NumericalEarth.stateindex(α::SurfaceTypeAlbedo, i, j, k, grid, time, loc, args...)
    @inbounds hˢⁿ = α.snow_thickness[i, j, 1]
    @inbounds Tₛ  = α.surface_temperature[i, j, 1]

    melting = Tₛ ≥ α.melting_temperature
    αˢⁿ = ifelse(melting, α.melting_snow_albedo, α.snow_albedo)
    αˢⁱ = ifelse(melting, α.melting_ice_albedo, α.ice_albedo)

    return ifelse(hˢⁿ ≥ α.minimum_snow_depth, αˢⁿ, αˢⁱ)
end
