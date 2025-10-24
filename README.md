# MakieGlyphMarkers

The `scatter` function can hande a `marker` of type `Char`.
In principle, this allows for arrows heads based on Unicode glyphs.

But there are two drawbacks:
    1) It is difficult to match some linewith and the marker-linewidth.
    2) Usually, the glyphs are contained in some bounding box, so precise alignment is difficult.

## Solution
`BezierPath` markers are allowed, too! 
Given a font, we can trace a `Char` to obtain a `BezierPath` representing its glyph.
Then, alignment and scaling becomes easier.

The function 
```julia 
glyphmarker(
    glyph::Char, font::Union{Symbol, FreeTypeAbstraction.FTFont};
    halign=:glyph, valign=:glyph, scaling=:none
)
```
does so. 
* Possible `halign` values are `:glyph`, `:left`, `:center`, `:right`.  
  This determines horizontal positioning within the glyphs bounding box.  
  The value `:glyph` does not change positioning.
* Possible `valign` values are `:glyph`, `:top`, `:center`, `:bottom`.  
  This determines vertical positioning within the glyphs bounding box.
* Possible `scaling` values are:  
  - `:none`
  - `:unitbox` scale (non-uniformly) to box of unit height and unit awidth;
  - `:unitheight` scale to box of unit height;
  - `:unitwidth` scale to box of unit width;
  - `:font` scale according to font units per design square;
  - `:underline_thickness` scale vertically to match underline thickness of font;
  - `num::Number` scale with `num`;
  - `nums::Vector{<:Number}` scale with `nums`;
  - `(cmd, ch)::Tuple{Symbol, Char}` where cmd is either `:inkheight` or `:inkwidth`.  
    If `cmd==:inkheight`, scale the box such that one height unit corresponds to the height of `ch`.  
    Similar, `cmd==:inkwidth` matches width units to `ch`. 

There is a derived function `arrowmarker` to set the keyword arguments and scale boxes acorrding to the height of `'_'`.

## Default Arrows
The dict `arrows` has some arrow-heads based on the [JuliaMono font](https://juliamono.netlify.app/).

![default arrow style figure](./scripts/arrows_default.png)
![curly arrow style figure](./scripts/arrows_curly.png)
![dcurly arrow style figure](./scripts/arrows_dcurly.png)
![double arrow style figure](./scripts/arrows_double.png)
![nested arrow style figure](./scripts/arrows_nested.png)
![triag arrow style figure](./scripts/arrows_triag.png)
![slimtriag arrow style figure](./scripts/arrows_slimtriag.png)
![blacktriag1 arrow style figure](./scripts/arrows_blacktriag1.png)
![blacktriag2 arrow style figure](./scripts/arrows_blacktriag2.png)
![blacktriag3 arrow style figure](./scripts/arrows_blacktriag3.png)
![equilateral arrow style figure](./scripts/arrows_equilateral.png)
![bwequilateral arrow style figure](./scripts/arrows_bwequilateral.png)


```julia
using CairoMakie
import MakieGlyphMarkers as MG

function arrow_style_figure(arrstyle=:default; arrows=MG.arrows)
	fig = Figure(; size=(200, 200))
	ax = Axis(fig[1,1]; 
		title = string(arrstyle),
		titlesize = 10f0,
		aspect = DataAspect(),
		limits = ((-2.5, 2.5), (-2.5, 2.5))
	)
	lines!(ax, [Point2(0, -2), Point2(0, 2),]; color=:black, linewidth=2f0)
	lines!(ax, [Point2(-2, 0), Point2(2, 0),]; color=:black, linewidth=2f0)

	for (pos, dir) in [
		((-2, 0), :left),
		((2, 0), :right),
		((0, 2), :up),
		((0, -2), :down),
	]
		marker = arrows[arrstyle][dir]
		scatter!(ax, pos; marker, markersize=2f0)
	end

	return fig
end

for arrstyle in keys(MG.arrows)
    fig = arrow_style_figure(arrstyle)
    save(joinpath(@__DIR__, "arrows_$(arrstyle).png"), fig)
end
```

