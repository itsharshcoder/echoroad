uniform sampler2D contact_map : filter_linear,repeat_disable;
uniform vec2 contact_origin;
float ground_contact(vec2 pos){
	return texture(contact_map,(pos-contact_origin)/600.).r;
}
