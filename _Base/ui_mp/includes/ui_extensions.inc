// Live integer readout drawn just past a CHOICE_DVARSLIDER track.
#define CHOICE_DVARINT_VALUE( itemIndex, dvarArg ) \
	itemDef \
	{ \
		type			ITEM_TYPE_TEXT \
		rect			CHOICE_ORIGIN( itemIndex ) (CHOICE_SIZE_X+160) CHOICE_SIZE_Y CHOICE_HORIZONTAL_ALIGN CHOICE_VERTICAL_ALIGN \
		textalign		ITEM_ALIGN_MIDDLE_LEFT \
		textalignx		(CHOICE_SIZE_X+124) \
		textfont		UI_FONT_NORMAL \
		textscale		CHOICE_TEXTSIZE \
		textstyle		ITEM_TEXTSTYLE_SHADOWED \
		forecolor		CHOICE_TEXTCOLOR \
		exp				text( dvarInt( dvarArg ) ) \
		decoration \
		visible			1 \
	}
