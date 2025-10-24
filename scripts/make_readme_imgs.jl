using Pkg
Pkg.activate(@__DIR__)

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