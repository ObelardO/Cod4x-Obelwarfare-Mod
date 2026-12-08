// Slider whose caption, highlight, and track all honor visArg.
#define CHOICE_DVARSLIDER_FULL_VIS( itemIndex, textArg, dvarArg, defaultArg, minArg, maxArg, actionArg, visArg ) \
	CHOICE_BUTTON_BG( itemIndex, visArg ) \
	CHOICE_HIGHLIGHT( itemIndex, visArg ) \
	CHOICE_CAPTION_VIS( itemIndex, textArg, visArg ) \
	itemDef \
	{ \
		type			ITEM_TYPE_SLIDER \
		dvarfloat		dvarArg defaultArg minArg maxArg \
		rect			CHOICE_ORIGIN( itemIndex ) (CHOICE_SIZE_X+120) CHOICE_SIZE_Y CHOICE_HORIZONTAL_ALIGN CHOICE_VERTICAL_ALIGN \
		textalign		ITEM_ALIGN_MIDDLE_LEFT \
		textalignx		(CHOICE_SIZE_X+20) \
		textscale		CHOICE_TEXTSIZE \
		textstyle		ITEM_TEXTSTYLE_SHADOWED \
		style			WINDOW_STYLE_FILLED \
		forecolor		CHOICE_TEXTCOLOR \
		visible			visArg \
		CHOICE_SCRIPTS_ACTION( itemIndex, actionArg ) \
	}

// Live integer readout drawn just past a CHOICE_DVARSLIDER track.
#define CHOICE_DVARINT_VALUE_VIS( itemIndex, dvarArg, visArg ) \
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
		visible			visArg \
	}

#define CHOICE_DVARINT_VALUE( itemIndex, dvarArg ) \
	CHOICE_DVARINT_VALUE_VIS( itemIndex, dvarArg, 1 )
