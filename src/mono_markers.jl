function arrowmarker(glyph, face; direction=:right, kwargs...)
    if direction==:right
        halign = :right
        valign = :center
    elseif direction==:left
        halign = :left
        valign = :center
    elseif direction==:top
        halign = :center
        valign = :top
    else
        halign = :center
        valign = :bottom
    end
    scaling = (:inkheight, '_')
    return glyphmarker(glyph, face; halign, valign, scaling, kwargs...)
end

function _build_arrows(jmono=jmono[])
    global arrows
    arrs = empty(arrows)
    build_arrows!(arrs, jmono)
    return arrs
end

function build_arrows!(arrows, jmono=jmono[])
    direction = :left
    _arr_left = arrowmarker('<', jmono; direction)
    _arr_curly_left = arrowmarker('≺', jmono; direction)

    halign=:center
    _arr_double_left = arrowmarker('≪', jmono; direction, halign)
    _arr_dcurly_left = arrowmarker('⪻', jmono; direction, halign)
   
    halign = :right
    _arr_nested_left = arrowmarker('⪡', jmono; direction, halign)
    _arr_triag_left = arrowmarker('⨞', jmono; direction, halign)
    _arr_slimtriag_left = arrowmarker('⦉', jmono; direction, halign)
    _arr_blacktriag1_left = arrowmarker('◀', jmono; direction, halign)
    _arr_blacktriag2_left = arrowmarker('◂', jmono; direction, halign)
    _arr_blacktriag3_left = arrowmarker('◄', jmono; direction, halign)

    _arr_bwequilateral_left = arrowmarker('⮘', jmono; direction, halign)
    _arr_equilateral_left = arrowmarker('⮜', jmono; direction, halign)

    b = Makie.bbox(_arr_bwequilateral_left)
    offset = Makie.Point2(Makie.width(b) * 32/99, 0)
    _arr_bwequilateral_left = Makie.translate(_arr_bwequilateral_left, offset)
    
    b = Makie.bbox(_arr_equilateral_left)
    offset = Makie.Point2(Makie.width(b) * 32/99, 0)
    _arr_equilateral_left = Makie.translate(_arr_equilateral_left, offset)

    _arrows = Dict(
        :default => _arrow_subdict(_arr_left),
        :curly => _arrow_subdict(_arr_curly_left),
        :double => _arrow_subdict(_arr_double_left),
        :nested => _arrow_subdict(_arr_nested_left),
        :dcurly => _arrow_subdict(_arr_dcurly_left),
        :triag => _arrow_subdict(_arr_triag_left),
        :slimtriag => _arrow_subdict(_arr_slimtriag_left),
        :blacktriag1 => _arrow_subdict(_arr_blacktriag1_left),
        :blacktriag2 => _arrow_subdict(_arr_blacktriag2_left),
        :blacktriag3 => _arrow_subdict(_arr_blacktriag3_left),
        :bwequilateral => _arrow_subdict(_arr_bwequilateral_left),
        :equilateral => _arrow_subdict(_arr_equilateral_left),
    )
    merge!(arrows, _arrows)
end

const rad_right = π
const rad_down = π / 2
const rad_up = 3 * π / 2
_rot_left(arr_left) = arr_left
_rot_right(arr_left) = Makie.rotate(arr_left, rad_right)
_rot_down(arr_left) = Makie.rotate(arr_left, rad_down)
_rot_up(arr_left) = Makie.rotate(arr_left, rad_up)

function _arrow_subdict(arr_left)
    Dict(
        :left => _rot_left(arr_left),
        :right => _rot_right(arr_left),
        :up => _rot_up(arr_left),
        :down => _rot_down(arr_left),
    )
end