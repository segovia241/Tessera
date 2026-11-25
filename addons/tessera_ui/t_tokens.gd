class_name TTokens
extends RefCounted
## Design tokens of the Tessera UI: spacing, radii, font sizes, touch targets, breakpoints and the
## names of every theme type variation. Colors live in [TPalette]. See docs/dev/UI.md.

const THEME_LIGHT_PATH := "res://addons/tessera_ui/theme/tessera_theme.tres"
const THEME_DARK_PATH := "res://addons/tessera_ui/theme/tessera_theme_dark.tres"
const FONT_PATH := "res://addons/tessera_ui/fonts/AdwaitaSans-Regular.ttf"

const SPACE_XS := 4
const SPACE_S := 8
const SPACE_M := 12
const SPACE_L := 16
const SPACE_XL := 24
const SPACE_XXL := 32
const SPACE_XXXL := 48

const RADIUS_S := 8
const RADIUS_M := 12
const RADIUS_L := 16
const RADIUS_XL := 24
const RADIUS_PILL := 999

const FONT_CAPTION := 13
const FONT_SMALL := 14
const FONT_BODY := 16
const FONT_SUBTITLE := 18
const FONT_TITLE := 24
const FONT_DISPLAY := 32

const WEIGHT_REGULAR := 420
const WEIGHT_MEDIUM := 560
const WEIGHT_BOLD := 680

const TOUCH_MIN := 44
const TOUCH_COMFORT := 48
const ICON_SIZE := 22
const ICON_SIZE_LARGE := 40

const PHONE_MAX_WIDTH := 600
const TABLET_MAX_WIDTH := 1024
const DIALOG_MAX_WIDTH := 520
const CONTENT_MAX_WIDTH := 1120

enum Breakpoint { PHONE, TABLET, DESKTOP }

const PRIMARY_BUTTON := &"PrimaryButton"
const SECONDARY_BUTTON := &"SecondaryButton"
const DANGER_BUTTON := &"DangerButton"
const FLAT_BUTTON := &"FlatButton"
const ICON_BUTTON := &"IconButton"
const FAB_BUTTON := &"FabButton"
const SEGMENT_BUTTON := &"SegmentButton"
const TOAST_BUTTON := &"ToastButton"

const DISPLAY := &"Display"
const TITLE := &"Title"
const SUBTITLE := &"Subtitle"
const BODY_STRONG := &"BodyStrong"
const SECONDARY_TEXT := &"SecondaryText"
const CAPTION := &"Caption"
const FIELD_LABEL := &"FieldLabel"
const ERROR_TEXT := &"ErrorText"
const APP_BAR_TITLE := &"AppBarTitle"
const CARD_TITLE := &"CardTitle"
const DIALOG_TITLE := &"DialogTitle"
const TOAST_TEXT := &"ToastText"

const BACKGROUND := &"Background"
const SURFACE := &"Surface"
const CARD := &"Card"
const CARD_FLUSH := &"CardFlush"
const CARD_HOVER := &"CardHover"
const CARD_PRESSED := &"CardPressed"
const LIST_ITEM := &"ListItem"
const LIST_ITEM_HOVER := &"ListItemHover"
const LIST_ITEM_PRESSED := &"ListItemPressed"
const APP_BAR := &"AppBar"
const TOOLBAR := &"Toolbar"
const SIDEBAR := &"Sidebar"
const BOTTOM_SHEET := &"BottomSheet"
const DIALOG_PANEL := &"DialogPanel"
const SHEET_PANEL := &"SheetPanel"
const SCRIM := &"Scrim"
const TOAST_PANEL := &"ToastPanel"
const SEGMENTED_BAR := &"SegmentedBar"
const MAP_AREA := &"MapArea"
const ICON_BADGE := &"IconBadge"

const LINE_EDIT_ERROR := &"LineEditError"

const COLORS_TYPE := &"TColors"

const VARIATIONS := {
	PRIMARY_BUTTON: &"Button", SECONDARY_BUTTON: &"Button", DANGER_BUTTON: &"Button",
	FLAT_BUTTON: &"Button", ICON_BUTTON: &"Button", FAB_BUTTON: &"Button",
	SEGMENT_BUTTON: &"Button", TOAST_BUTTON: &"Button",
	DISPLAY: &"Label", TITLE: &"Label", SUBTITLE: &"Label", BODY_STRONG: &"Label",
	SECONDARY_TEXT: &"Label", CAPTION: &"Label", FIELD_LABEL: &"Label", ERROR_TEXT: &"Label",
	APP_BAR_TITLE: &"Label", CARD_TITLE: &"Label", DIALOG_TITLE: &"Label", TOAST_TEXT: &"Label",
	BACKGROUND: &"PanelContainer", SURFACE: &"PanelContainer", CARD: &"PanelContainer",
	CARD_FLUSH: &"PanelContainer", CARD_HOVER: &"PanelContainer", CARD_PRESSED: &"PanelContainer", LIST_ITEM: &"PanelContainer",
	LIST_ITEM_HOVER: &"PanelContainer", LIST_ITEM_PRESSED: &"PanelContainer",
	APP_BAR: &"PanelContainer", TOOLBAR: &"PanelContainer", SIDEBAR: &"PanelContainer",
	BOTTOM_SHEET: &"PanelContainer", DIALOG_PANEL: &"PanelContainer", SHEET_PANEL: &"PanelContainer",
	SCRIM: &"PanelContainer", TOAST_PANEL: &"PanelContainer", SEGMENTED_BAR: &"PanelContainer",
	MAP_AREA: &"PanelContainer", ICON_BADGE: &"PanelContainer",
	LINE_EDIT_ERROR: &"LineEdit",
}

const BUTTON_VARIATIONS: Array[StringName] = [
	&"Button", PRIMARY_BUTTON, SECONDARY_BUTTON, DANGER_BUTTON, FLAT_BUTTON, ICON_BUTTON,
	FAB_BUTTON, SEGMENT_BUTTON, TOAST_BUTTON,
]


static func breakpoint_for_width(width: float) -> Breakpoint:
	if width < PHONE_MAX_WIDTH:
		return Breakpoint.PHONE
	if width < TABLET_MAX_WIDTH:
		return Breakpoint.TABLET
	return Breakpoint.DESKTOP
