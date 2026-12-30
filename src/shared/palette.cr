# Centralized Color Palettes & Alpha Helpers for Solo Oasis : Unlimited Places (PS2)
# Eliminates raw inline `Color.new(...)` magic RGBA literals across Host UI, Loading Screens,
# `RoomBase`, and all 32 `COV1` room overlays.

require "citrine"

module SoloOasis
  module Palette
    # Re-exported standard opaque & transparent base colors from `Citrine::Color`
    WHITE       = Color::WHITE
    BLACK       = Color::BLACK
    RED         = Color::RED
    TRANSPARENT = Color::TRANSPARENT

    # Applies dynamic 8-bit opacity (`0..255`) to any named `Palette` color without magic RGB literals.
    def self.with_alpha(base : Color, alpha : Int32 | UInt8) : Color
      a = alpha.is_a?(UInt8) ? alpha : alpha.clamp(0, 255).to_u8
      Color.new(base.r, base.g, base.b, a)
    end

    # Constructs a neutral grayscale shade (`lum` in `0..255`) with explicit `alpha`.
    def self.grayscale(lum : Int32 | UInt8, alpha : Int32 | UInt8 = 255_u8) : Color
      l = lum.is_a?(UInt8) ? lum : lum.clamp(0, 255).to_u8
      a = alpha.is_a?(UInt8) ? alpha : alpha.clamp(0, 255).to_u8
      Color.new(l, l, l, a)
    end

    # -------------------------------------------------------------------------
    # Soup Track Brand Palette (Loading Screen Progress Fill)
    # -------------------------------------------------------------------------
    TRACK_HUB_CREAM       = Color.new(255_u8, 250_u8, 236_u8, 240_u8)
    TRACK_BEEF_CRIMSON    = Color.new(214_u8, 76_u8, 64_u8, 240_u8)
    TRACK_CHICKEN_GOLD    = Color.new(242_u8, 188_u8, 64_u8, 240_u8)
    TRACK_VEGGIE_GREEN    = Color.new(86_u8, 198_u8, 114_u8, 240_u8)
    TRACK_MUSHROOM_VIOLET = Color.new(188_u8, 92_u8, 232_u8, 240_u8)

    # -------------------------------------------------------------------------
    # Starting Room Hub Completion Rings (`R00`)
    # -------------------------------------------------------------------------
    HUB_RING_BEEF     = Color.new(232_u8, 64_u8, 56_u8, 245_u8)
    HUB_RING_VEGGIE   = Color.new(72_u8, 208_u8, 104_u8, 245_u8)
    HUB_RING_CHICKEN  = Color.new(244_u8, 204_u8, 52_u8, 245_u8)
    HUB_RING_MUSHROOM = Color.new(186_u8, 84_u8, 240_u8, 248_u8)
    HUB_PULSE_RING    = Color.new(192_u8, 92_u8, 246_u8, 255_u8)
    HUB_PULSE_HALO    = Color.new(210_u8, 120_u8, 255_u8, 255_u8)
    HUB_RING_SHADOW   = Color.new(12_u8, 10_u8, 16_u8, 255_u8)

    # -------------------------------------------------------------------------
    # Boot Logo, Loading Bar & Pause / Options Menu Chrome
    # -------------------------------------------------------------------------
    BOOT_CANVAS_CREAM      = Color.new(255_u8, 250_u8, 238_u8, 255_u8)
    SKY_FALLBACK_BLUE      = Color.new(58_u8, 106_u8, 152_u8, 255_u8)
    LOAD_BAR_BORDER        = Color.new(18_u8, 36_u8, 58_u8, 145_u8)
    LOAD_BAR_TRACK         = Color.new(240_u8, 248_u8, 255_u8, 100_u8)
    LOAD_BAR_SHEEN         = Color.new(255_u8, 255_u8, 255_u8, 160_u8)
    PAUSE_BACKDROP_DIM     = Color.new(8_u8, 8_u8, 12_u8, 185_u8)
    PAUSE_PANEL_TINT       = Color.new(255_u8, 255_u8, 255_u8, 240_u8)
    PAUSE_PANEL_FALLBACK   = Color.new(26_u8, 22_u8, 32_u8, 240_u8)
    OPTIONS_PANEL_FALLBACK = Color.new(242_u8, 245_u8, 250_u8, 255_u8)
    PAUSE_BTN_SELECTED     = Color.new(255_u8, 240_u8, 150_u8, 255_u8)
    PAUSE_BTN_IDLE         = Color.new(210_u8, 206_u8, 214_u8, 225_u8)
    MENU_INK_DARK          = Color.new(10_u8, 10_u8, 14_u8, 255_u8)

    # -------------------------------------------------------------------------
    # Room Atmospheres, Fog & Proximity Card Typography
    # -------------------------------------------------------------------------
    ROOM_VOID_DARK      = Color.new(6_u8, 6_u8, 8_u8, 255_u8)
    SAD_CACTUS_MINT_SKY = Color.new(127_u8, 240_u8, 217_u8, 255_u8)
    DUNGEON2_WARM_HAZE  = Color.new(255_u8, 249_u8, 228_u8, 255_u8)
    FLATGRASS_FOG_WHITE = Color::WHITE
    DARK_ROOM_FOG_BLACK = Color::BLACK

    CARD_INK_DARK       = Color.new(12_u8, 10_u8, 14_u8, 255_u8)
    CARD_PAPER_HALO     = Color.new(238_u8, 238_u8, 234_u8, 255_u8)
    TEXT_OUTLINE_DARK   = Color.new(12_u8, 8_u8, 14_u8, 255_u8)
    TEXT_WARM_IVORY     = Color.new(255_u8, 249_u8, 232_u8, 255_u8)
    FALLBACK_INK_DARK   = Color.new(12_u8, 10_u8, 10_u8, 255_u8)
    FALLBACK_TEXT_LIGHT = Color.new(248_u8, 244_u8, 236_u8, 255_u8)

    # -------------------------------------------------------------------------
    # Per-Room Gameplay Accents
    # -------------------------------------------------------------------------
    DIALPAD_FOCUS_HALO      = Color.new(255_u8, 236_u8, 120_u8, 150_u8)
    DIALPAD_KEY_PRESSED     = Color.new(128_u8, 132_u8, 148_u8, 255_u8)
    DIALPAD_KEY_IDLE        = Color.new(255_u8, 252_u8, 220_u8, 255_u8)
    DUNGEON1_LOG_GOLD       = Color.new(255_u8, 184_u8, 12_u8, 255_u8)
    DUNGEON1_LOG_OUTLINE    = Color.new(13_u8, 8_u8, 13_u8, 255_u8)
    SAD_CACTUS_HURT_RED     = Color::RED
    SAD_CACTUS_SCORE_GOLD   = Color.new(255_u8, 232_u8, 128_u8, 255_u8)
    TOPPLE_CLOUD_MIST       = Color.new(118_u8, 110_u8, 136_u8, 96_u8)
    TOPPLE_CLOUD_EDGE       = Color.new(118_u8, 110_u8, 136_u8, 0_u8)
    TOPPLE_POEM_GOLD        = Color.new(255_u8, 186_u8, 12_u8, 250_u8)
    TOPPLE_POEM_SHADOW_NEAR = Color.new(0_u8, 0_u8, 0_u8, 235_u8)
    TOPPLE_POEM_SHADOW_FAR  = Color.new(0_u8, 0_u8, 0_u8, 200_u8)
    SPACE_STAR_FADE_END     = Color.new(255_u8, 255_u8, 255_u8, 48_u8)
    SPACE_ORBIT_TETHER_NEAR = Color.new(235_u8, 240_u8, 255_u8, 210_u8)
    SPACE_ORBIT_TETHER_FAR  = Color.new(235_u8, 240_u8, 255_u8, 16_u8)
    DUNGEON2_MONEY_GOLD     = Color.new(250_u8, 214_u8, 86_u8, 255_u8)
    LISTENING_PARTICLE_END  = Color.new(255_u8, 255_u8, 255_u8, 40_u8)
    SKULL_QUEST_MINT        = Color.new(135_u8, 245_u8, 175_u8, 235_u8)
    HELICOPTER_CLOUD_TINT   = Color.new(255_u8, 255_u8, 255_u8, 62_u8)
    WORKPLACE_STATIC_TINT   = Color.new(255_u8, 255_u8, 255_u8, 24_u8)
  end
end
