attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;
varying vec3 v_world;
varying vec3 v_normal;
varying vec4 v_colour;
void main()
{
    vec4 world = gm_Matrices[MATRIX_WORLD] * vec4(in_Position, 1.0);
    v_world = world.xyz;
    v_normal = (gm_Matrices[MATRIX_WORLD] * vec4(in_Normal, 0.0)).xyz;
    v_colour = in_Colour;
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(in_Position, 1.0);
}
