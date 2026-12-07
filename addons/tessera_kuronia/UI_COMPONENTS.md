# Kuronia UI components

Every Kuronia screen is made of the reusable pieces in `screens/common/` (`kuronia_ui_*.tscn`).
A piece is the only place that names its texture, its font and its colours, so changing one of
them there changes it in every screen that instances it. A new screen is built by instancing these
pieces, not by copying nodes; a part that is missing is added here first, then used.

The rules of the owner for Kuronia: pixel art at 1:1 (640x360), the game's fonts with their shadow
(the roles of `fonts/ui/`), everything usable by touch and by keyboard, no touch pad over a
screen that is played by touch.

## The pieces

| Piece | What it is | How to use it |
|---|---|---|
| `kuronia_ui_title.tscn` | An icon and a title at the top left | Override `Icon:texture` and `Name:text` (a translation key) |
| `kuronia_ui_section_plate.tscn` | The dark slanted plate that names a group of rows | Override `Name:text`; for options see `kuronia_option_header.tscn` |
| `kuronia_ui_card.tscn` | A white rounded card with blue border and a text | Override `Text:text`; resize the card and set the text's width to twice the card's (the text is drawn at scale 0.5) |
| `kuronia_ui_pill_button.tscn` | The white pill that turns dark with a cursor when selected | Set `text_key`; give the screen's selected-frame property the instance's `Selected` node |
| `kuronia_ui_row_frame.tscn` | The frame of a list row, normal and selected | Instance it as `Frame` in a row; the row's `selected_frame` is `Frame/SelectedFrame` |

Colours live in three places only: the textures in `art/ui/`, the font roles in `fonts/ui/` and the
card's style in `kuronia_ui_card.tscn`; all of them are listed in [PALETTE.md](PALETTE.md). Pieces not listed here do not exist yet.

## Text

- A text is a label of the piece, drawn at scale 0.5 with a font role of `fonts/ui/`: `kuronia_ui_text`
  on light, `kuronia_ui_text_inverse` on dark, `kuronia_ui_value` for values, `kuronia_ui_muted` for
  secondary text. The shadow comes with the role; never write a font or a colour in a scene. The
  roles, the font behind them and the colours are in [PALETTE.md](PALETTE.md) ("The light screens").
- The text of a screen is a key of `i18n/kuronia.csv`; the scene's sample text is only for looking
  at it in the editor.

## Making a screen

1. Give the screen its own background (a TextureRect with its own picture in the screen's art folder, never shared with another screen) and instance `kuronia_ui_title`; set the title's icon and key.
2. Add the pieces the screen needs; put their keys in `i18n/kuronia.csv`.
3. A list of rows: a scene per kind of row with the piece `kuronia_ui_row_frame` as its `Frame`,
   a `Name` label and its controls; the screen's script comes from Tessera (`addons/tessera_runtime`
   or `addons/tessera_pokebw2`), the scene gives it the nodes through its exported properties.
4. Look at it at 640x360, then register it in `app/module.gd`.

## Where it is used

- Options (`screens/options/`): every piece above.

## Colour theory (every screen)

The owner asked (2026-12-07) that every UI is made with colour theory. Before a screen is accepted:

1. **Value first.** The screen reads in black and white before it reads in colour: the screen is the
   darkest, rows a step lighter, the selection the strongest change, text the lightest on dark (or
   Ink on a light plate). Check it with the screenshot in greyscale.
2. **60 / 30 / 10.** About 60 % the screen's colour (Night), 30 % the pieces (Row, Band, Row rim),
   10 % or less colour that calls (Accent, Blue) and a pinch of the mark (Yellow, under 1 %). Options
   measured 46 % Night, 40 % Row and Band, 10 % Accent and Blue, 3.5 % Frost, 0.2 % Yellow.
3. **One hue family and one complement.** Blues for everything (analogous: Night, Band, Row, Blue,
   Accent) and Yellow, its complement, only for what is selected or chosen, so the eye finds it at
   once. A new colour is added to PALETTE.md first; red is kept for alerts.
4. **Contrast, measured.** Text on its background 4.5:1 or more (13 px text is small); graphics and
   large text 3:1. Measured on options: Frost on Row 10.9, Ice on Row 7.8, Ink on Yellow 11.9, Frost
   on the selected Blue 6.5, Ice on it 4.6, Steel on Row 4.8, Accent on Row 4.7. Rows on the screen
   are 1.3:1 and are told apart by their rim and edge, not by colour alone.
5. **Saturation marks importance.** The dull colours are the background, the saturated ones (Accent,
   Blue, Yellow) are what can be pressed or is selected. Never saturate a background.
6. **Not by colour alone.** The selection also changes shape (the white outline, the cursor, the
   stripe), so it reads for people who do not see the colour.
7. **Same role, same colour** across screens: Yellow always marks the selection, Accent always marks
   a control, Ice always a value.

To measure: contrast with the formula of WCAG 2 on the two hex values of PALETTE.md; shares of
colour by counting the pixels of a 640x360 capture in groups (screen, pieces, accent, light, mark).

## Text and background: what goes with what

Method (2026-12-07): the rules of WCAG 2 for contrast (4.5:1 for small text, 3:1 for large text and
graphics, 7:1 as the target for body text) and of colour theory (value before hue, harmony by hue
family, vibration of saturated complements), checked by calculating every text colour of the palette
on every background of the palette. The game's text is a thin pixel font drawn at 13 px, which counts
as small text: aim at 7:1, never go under 4.5:1.

Contrast of each text colour (rows) on each background (columns); `*` 7 or more, `+` 4.5 or more,
`~` 3 or more, nothing: not to be used.

| Text \ Background | Night | Night grid | Band | Row | Row rim | Blue | Accent | Yellow | Frost | Ice | Steel |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Ink | | | | | | | 6.9+ | 11.9* | 16.1* | 11.5* | 7.0+ |
| Frost | 14.6* | 13.0* | 10.1* | 11.0* | 6.9+ | 6.5+ | | | | | |
| Ice | 10.4* | 9.3* | 7.2* | 7.8* | 4.9+ | 4.6+ | | | | | |
| Steel | 6.3+ | 5.6+ | 4.4~ | 4.8+ | 3.0~ | | | | | | |
| Accent | 6.3+ | 5.6+ | 4.4~ | 4.7+ | 3.0~ | | | | | | |
| Yellow | 10.8* | 9.6* | 7.5* | 8.1* | 5.1+ | 4.8+ | | | | | |

### The rules

1. **Choose the background from the text's brightness, not from its hue.** The text colour sets how
   bright a background may be (luminance Y, WCAG): Frost on a background with Y up to 0.156 (4.5:1)
   or 0.083 (7:1); Ice up to 0.097 or 0.045; Yellow up to 0.103 or 0.049; Steel and Accent up to 0.040
   (4.5:1 only); Ink from Y 0.210 (4.5:1) or 0.355 (7:1). Night is 0.014, Row 0.035, Band 0.042, Row
   rim 0.085, Blue 0.093: so Steel and Accent text do not go on the Band, the Row rim or the Blue.
2. **Light text on dark, dark text on light, nothing in the middle.** Backgrounds of mid brightness
   (L* 40 to 60) fail with both. Text is at least 60 points of lightness (CIELAB L*) away from its
   background for names and values (Frost 95 on Night 12), and 40 points for secondary text.
3. **Same hue family, different value.** Text and background are both blue-tinted: Frost (hue 213,
   saturation 9 %) on Night (hue 215): the text is a tint of the background, so it rests the eye.
   Never pure white `#FFFFFF` on pure black: it glows and tires; use Frost on Night.
4. **A saturated complement is for marks, not for text blocks.** Yellow on blue has a big value gap
   (4.8 to 10.8) so a word or a pill in Yellow reads, but a paragraph in it tires, and two saturated
   colours of the same brightness next to each other vibrate (Accent text on Yellow, Yellow on Ice:
   1.0 to 1.7, never).
5. **The saturation of a background stays low, the text's too.** A background of more than about 70 %
   saturation behind small text fringes; the screen is dull blue (Night), the saturated Blue is only
   under the selected row and its text is a light tint (Frost, Ice).
6. **A coloured text on a coloured background: value gap first.** Ice or Accent text, only on Night,
   Night grid, Row (and Band for Ice). Steel (secondary text) never on the Band, Rim or Blue.
7. **The shadow follows the background, not the text.** The one-pixel shadow of light text is Ink (the
   darkest, so it cuts the letter from the background); of dark text on a light plate it is a mid
   tone (`#9EB0C7`). A shadow as bright as its background disappears; as bright as its text it blurs.
8. **A text over a picture or a gradient goes on a plate.** The cards, plates and pills exist for
   that: the text rests on a flat piece of the table above, never straight on the grid or the band
  .
9. **Check it each time:** every new pair of text and background is calculated (WCAG formula on the
   two hex values) and put in this table before it is used; a pair under 4.5:1 is not accepted.
