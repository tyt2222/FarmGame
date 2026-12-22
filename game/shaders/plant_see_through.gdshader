shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Palmeiras. Separado porque o discard encarece a sombra de tudo que o usa.
#define SEE_THROUGH
#include "res://shaders/plant.gdshaderinc"
