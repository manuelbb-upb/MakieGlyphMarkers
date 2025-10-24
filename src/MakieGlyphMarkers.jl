module MakieGlyphMarkers

import Makie
import Makie: MoveTo, LineTo, CurveTo, BezierPath, Point2, Point2f
import FreeType as FT
import FreeTypeAbstraction as FTA
using Pkg.Artifacts

const cmove_to = Ref{Ptr{Cvoid}}(0) 
const cline_to = Ref{Ptr{Cvoid}}(0) 
const cconic_to = Ref{Ptr{Cvoid}}(0) 
const ccubic_to = Ref{Ptr{Cvoid}}(0)
const outline_funcs = Ref{FT.FT_Outline_Funcs}()

const jmono_fpath = joinpath(artifact"juliamono", "JuliaMono-Regular.ttf")
const jmono = Ref{FTA.FTFont}()
const arrows = Dict{Symbol, Dict{Symbol, BezierPath}}()

function update_last_point!(trgt, p)
    lastp = trgt[:lastp]
    lastp[1] = p.x
    lastp[2] = p.y

    lower = trgt[:lower]
    lower .= min.(lower, lastp)

    upper = trgt[:upper]
    upper .= max.(upper, lastp)
    return trgt
end

function move_to(to::Ptr{FT.FT_Vector}, user::Ptr{Cvoid})::Cint
    p = Base.unsafe_load(to)
    trgt = Base.unsafe_pointer_to_objref(user)
    push!(trgt[:commands], MoveTo(p.x, p.y))
    update_last_point!(trgt, p)
    return zero(Cint)
end

function line_to(to::Ptr{FT.FT_Vector}, user::Ptr{Cvoid})::Cint
    p = Base.unsafe_load(to)
    trgt = Base.unsafe_pointer_to_objref(user)
    push!(trgt[:commands], LineTo(p.x, p.y))
    update_last_point!(trgt, p)
    return zero(Cint)
end

function conic_to(control::Ptr{FT.FT_Vector}, to::Ptr{FT.FT_Vector}, user::Ptr{Cvoid})::Cint
    c = Base.unsafe_load(control)
    p = Base.unsafe_load(to)
    trgt = Base.unsafe_pointer_to_objref(user)
    l = if isempty(trgt[:commands])
        zeros(2)
    else
        trgt[:lastp]
    end
    push!(trgt[:commands], Makie.quadratic_curve_to(l[1], l[2], c.x, c.y, p.x, p.y))
    update_last_point!(trgt, p)
    return zero(Cint)
end

function cubic_to(control::Ptr{FT.FT_Vector}, control2::Ptr{FT.FT_Vector}, to::Ptr{FT.FT_Vector}, user::Ptr{Cvoid})::Cint
    c = Base.unsafe_load(control)
    c2 = Base.unsafe_load(control2)
    p = Base.unsafe_load(to)
    trgt = Base.unsafe_pointer_to_objref(user)
    push!(trgt[:commands], Makie.CurveTo(c.x, c.y, c2.x, c2.y, p.x, p.y))
    update_last_point!(trgt, p)
    return zero(Cint)
end

function decomp(face, glyph; 
    halign=:glyph, valign=:glyph, scaling=:none
)
    global outline_funcs
    FTA.load_glyph(face, glyph)
    parsed = @lock face.lock begin
        user = Dict(:commands => Any[], :lastp => zeros(2), :lower => fill(Inf, 2), :upper => fill(-Inf, 2))
        GC.@preserve user begin 
            gl = Base.unsafe_load(face.glyph)
            FT.FT_Outline_Decompose(Ref(gl.outline), outline_funcs, Base.pointer_from_objref(user))
            user
        end
    end
    bp = _aligned_bezier_path(parsed, halign, valign)
    return _scale_bezier_path(bp, parsed, face, scaling)
end

function _aligned_bezier_path(parsed, halign, valign)
    bp = BezierPath(parsed[:commands])
    lower = parsed[:lower]
    upper = parsed[:upper]
    width = upper - lower
    Δx = Δy = 0
    if halign == :center
        Δx = -upper[1] + width[1]/2
    elseif halign == :right
        Δx = -upper[1]
    elseif halign == :left
        Δx = -lower[1]
    end
    if valign == :center
        Δy = -upper[2] + width[2]/2
    elseif valign == :top
        Δy = -upper[2]
    elseif valign == :bottom
        Δy = -lower[2]
    end
    return Makie.translate(bp, Point2(Δx,Δy))
end

function _scale_bezier_path(bp, parsed, face, scaling)
    scale_vec = nothing
    if scaling isa Symbol
        lower = parsed[:lower]
        upper = parsed[:upper]
        width = upper - lower
        if scaling == :unitbox
            s = 1 ./ width
            scale_vec = Point2(s)
        else
            s = nothing
            if scaling == :unitheight || scaling == :unitwidth
                i = scaling == :unitheight ? 2 : 1
                s = 1 / width[i]
            elseif scaling == :font
                s = 1 / face.units_per_EM
            elseif scaling == :underline_thickness
                s = 1 / face.underline_thickness
            end
            if isa(s, Number)
                scale_vec = Point2(s, s)
            end
        end
    elseif scaling isa Number && !isinf(s) && !isnan(s)
        scale_vec = Point2(s, s)
    elseif scaling isa Tuple{Number, Number} || scaling isa AbstractVector && length(scaling) >= 2
        s = [scaling[1], scaling[2]]
        scale_vec = Point2(s)
    elseif scaling isa Tuple{Symbol, Char}
        cmd, ch = scaling
        if cmd in (:inkheight, :inkwidth)
            FTA.load_glyph(face, ch)
            metrics = @lock face.lock unsafe_load(face.glyph).metrics
            ext = FTA.FontExtent(metrics, 1f0)
            if cmd == :inkheight
                s = 1/FTA.inkheight(ext)
            elseif cmd == :inkwidth
                s = 1/FTA.inkheight(ext)
            end
            scale_vec = Point2(s, s)
        end
    end
    if !isnothing(scale_vec) && !any(isinf(scale_vec)) && !any(isnan(scale_vec))
        bp = Makie.scale(bp, scale_vec)
    end
    return bp
end

function glyphmarker(glyph, font::Symbol=:regular; kwargs...)
    if !haskey(Makie.theme(:fonts), font)
        font = :regular
    end
    font_path = getindex(Makie.theme(:fonts), font)[]
    face = Makie.to_font(font_path)
    return glyphmarker(glyph, face; kwargs...)
end
function glyphmarker(glyph, face::FTA.FTFont; kwargs...)
    bp = decomp(face, glyph; kwargs...)
    return bp
end

include("mono_markers.jl")

function __init__()
    cmove_to[] = @cfunction(move_to, Cint, (Ptr{FT.FT_Vector}, Ptr{Cvoid}))
    cline_to[] = @cfunction(line_to, Cint, (Ptr{FT.FT_Vector}, Ptr{Cvoid}))
    cconic_to[] = @cfunction(conic_to, Cint, (Ptr{FT.FT_Vector}, Ptr{FT.FT_Vector}, Ptr{Cvoid}))
    ccubic_to[] = @cfunction(cubic_to, Cint, (Ptr{FT.FT_Vector}, Ptr{FT.FT_Vector}, Ptr{FT.FT_Vector}, Ptr{Cvoid}))

    outline_funcs[] = FT.FT_Outline_Funcs(
        cmove_to[],
        cline_to[],
        cconic_to[],
        ccubic_to[],
        zero(Cint),
        zero(FT.FT_Pos)
    )
    jmono[] = FTA.FTFont(jmono_fpath)
    build_arrows!(arrows, jmono[])
end


end # module MakieGlyphMarkers
