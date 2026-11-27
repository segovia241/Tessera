class_name TTokens
extends RefCounted
## Design tokens of the Tessera UI: spacing, radii, font sizes, touch targets, breakpoints and the
## names of every theme type variation. Colors live in [TPalette]. See docs/dev/UI.md.

const THEME_LIGHT_PATH: String = "res://addons/tessera_ui/theme/tessera_theme.tres"
const THEME_DARK_PATH: String = "res://addons/tessera_ui/theme/tessera_theme_dark.tres"
## The dense theme of tool screens (the map editor): smaller fields, buttons, lists and tabs.
const DENSE_THEME_LIGHT_PATH: String = "res://addons/tessera_ui/theme/tessera_theme_dense.tres"
const DENSE_THEME_DARK_PATH: String = "res://addons/tessera_ui/theme/tessera_theme_dense_dark.tres"
## Height of the dense theme's controls.
const DENSE_HEIGHT: int = 32
const RADIUS_DENSE: int = 6
const FONT_PATH: String = "res://addons/tessera_ui/fonts/AdwaitaSans-Regular.ttf"

const SPACE_XS: int = 4
## Between a field's label, its box and its message.
const SPACE_FIELD: int = 6
const SPACE_S: int = 8
const SPACE_M: int = 12
const SPACE_L: int = 16
const SPACE_XL: int = 24
const SPACE_XXL: int = 32
const SPACE_XXXL: int = 48

const RADIUS_S: int = 8
const RADIUS_M: int = 12
const RADIUS_L: int = 16
const RADIUS_XL: int = 24
const RADIUS_PILL: int = 999

const FONT_CAPTION: int = 13
const FONT_SMALL: int = 14
const FONT_BODY: int = 16
const FONT_SUBTITLE: int = 18
const FONT_TITLE: int = 24
const FONT_DISPLAY: int = 32

const WEIGHT_REGULAR: int = 420
const WEIGHT_MEDIUM: int = 560
const WEIGHT_BOLD: int = 680

const TOUCH_MIN: int = 44
const TOUCH_COMFORT: int = 48
const ICON_SIZE: int = 22
const ICON_SIZE_LARGE: int = 40

const PHONE_MAX_WIDTH: int = 600
const TABLET_MAX_WIDTH: int = 1024
const DIALOG_MAX_WIDTH: int = 520
const CONTENT_MAX_WIDTH: int = 1120

enum Breakpoint { PHONE, TABLET, DESKTOP }

const PRIMARY_BUTTON: StringName = &"PrimaryButton"
const SECONDARY_BUTTON: StringName = &"SecondaryButton"
const SLOT_BUTTON: StringName = &"SlotButton"
const DANGER_BUTTON: StringName = &"DangerButton"
const FLAT_BUTTON: StringName = &"FlatButton"
const ICON_BUTTON: StringName = &"IconButton"
const FAB_BUTTON: StringName = &"FabButton"
const SEGMENT_BUTTON: StringName = &"SegmentButton"
const TOAST_BUTTON: StringName = &"ToastButton"

const DISPLAY: StringName = &"Display"
const TITLE: StringName = &"Title"
const SUBTITLE: StringName = &"Subtitle"
const BODY_STRONG: StringName = &"BodyStrong"
const SECONDARY_TEXT: StringName = &"SecondaryText"
const CAPTION: StringName = &"Caption"
const FIELD_LABEL: StringName = &"FieldLabel"
const ERROR_TEXT: StringName = &"ErrorText"
const APP_BAR_TITLE: StringName = &"AppBarTitle"
const CARD_TITLE: StringName = &"CardTitle"
const DIALOG_TITLE: StringName = &"DialogTitle"
const TOAST_TEXT: StringName = &"ToastText"

const BACKGROUND: StringName = &"Background"
const SURFACE: StringName = &"Surface"
const CARD: StringName = &"Card"
const CARD_FLUSH: StringName = &"CardFlush"
const CARD_HOVER: StringName = &"CardHover"
const CARD_PRESSED: StringName = &"CardPressed"
const LIST_ITEM: StringName = &"ListItem"
const LIST_ITEM_HOVER: StringName = &"ListItemHover"
const LIST_ITEM_PRESSED: StringName = &"ListItemPressed"
const APP_BAR: StringName = &"AppBar"
const TOOLBAR: StringName = &"Toolbar"
const SIDEBAR: StringName = &"Sidebar"
const BOTTOM_SHEET: StringName = &"BottomSheet"
const DIALOG_PANEL: StringName = &"DialogPanel"
const SHEET_PANEL: StringName = &"SheetPanel"
const SCRIM: StringName = &"Scrim"
const TOAST_PANEL: StringName = &"ToastPanel"
const SEGMENTED_BAR: StringName = &"SegmentedBar"
const MAP_AREA: StringName = &"MapArea"
const ICON_BADGE: StringName = &"IconBadge"

const LINE_EDIT_ERROR: StringName = &"LineEditError"

const COLORS_TYPE: StringName = &"TColors"

const VARIATIONS: Dictionary = {
	PRIMARY_BUTTON: &"Button", SECONDARY_BUTTON: &"Button", SLOT_BUTTON: &"Button", DANGER_BUTTON: &"Button",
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
	&"Button", PRIMARY_BUTTON, SECONDARY_BUTTON, SLOT_BUTTON, DANGER_BUTTON, FLAT_BUTTON, ICON_BUTTON,
	FAB_BUTTON, SEGMENT_BUTTON, TOAST_BUTTON,
]


static func breakpoint_for_width(width: float) -> Breakpoint:
	if width < PHONE_MAX_WIDTH:
		return Breakpoint.PHONE
	if width < TABLET_MAX_WIDTH:
		return Breakpoint.TABLET
	return Breakpoint.DESKTOP
