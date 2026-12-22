shader_type spatial;
render_mode cull_back, specular_disabled;

// O mesmo, com corte por altura (interior do farol). Fica separado porque o discard encarece a sombra de tudo que o usa.
#define CUT
#include "res://shaders/shore.gdshaderinc"
