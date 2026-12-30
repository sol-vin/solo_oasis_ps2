# Named Engine, Display, Audio, Loading Screen, Pause Menu & HUD Constants
# Centralizes all layout coordinates, timing thresholds, and tuning scalars for `solo_oasis_ps2`.

module SoloOasis
  module Config
    # -------------------------------------------------------------------------
    # Display, Math & Frame Timing
    # -------------------------------------------------------------------------
    SCREEN_WIDTH     =          640
    SCREEN_HEIGHT    =          448
    SCREEN_CENTER_X  =          320
    SCREEN_CENTER_Y  =          224
    TARGET_FPS       =           60
    DEFAULT_FRAME_DT = 0.016667_f32
    MAX_FRAME_DT     =     0.05_f32

    PI_F32            = 3.1415927_f32
    TWO_PI            = 6.2831853_f32
    HALF_PI           = 1.5707964_f32
    DEFAULT_SPAWN_YAW = -HALF_PI

    # -------------------------------------------------------------------------
    # Audio Volume & Camera Sensitivity Tuning
    # -------------------------------------------------------------------------
    DEFAULT_MASTER_VOLUME_PCT =       85
    FULL_VOLUME_PCT           =      100
    VOLUME_STEP_PCT           =        5
    PERCENT_TO_UNIT           = 0.01_f32
    GLOBAL_FOOTSTEP_VOLUME    = 0.86_f32
    ROOM_FOOTSTEP_VOLUME      = 0.85_f32
    PAUSE_SCALE_UNITY_256     =      256
    PAUSE_SCALE_MAX_256       =     1024
    STREAM_VOL_MAX_255        =      255
    STREAM_VOL_DIVISOR        =   10_000

    DEFAULT_LOOK_SENSITIVITY =   2.65_f32
    MIN_LOOK_SENSITIVITY     =    0.4_f32
    MAX_LOOK_SENSITIVITY     =    9.0_f32
    SENS_MILLI_SCALE         = 1000.0_f32
    SENS_MILLI_INV           =  0.001_f32
    SENS_MILLI_MIN           =        650
    SENS_MILLI_MAX           =       6050
    SENS_MILLI_SPAN          =       5400
    SENS_MILLI_STEP          =        270

    # -------------------------------------------------------------------------
    # Hardware Profiler, Telemetry & Automated Soak Tour
    # -------------------------------------------------------------------------
    PROFILER_WARMUP_FRAMES      =          2
    PROFILER_MAX_VALID_US       =    500_000
    FPS10_NUMERATOR             = 10_000_000
    FPS10_CAP                   =        600
    VRAM_BLOCK_BYTES            =        256
    BYTES_PER_KB                =       1024
    SOAK_LOG_INTERVAL_FRAMES    =        120
    MS_PER_SECOND               = 1000.0_f32
    AUTO_TOUR_DEFAULT_DWELL     =         12
    AUTO_TOUR_YAW_SPEED_RAD_SEC =    4.2_f32

    # -------------------------------------------------------------------------
    # Phased Double-Buffered Boot & Room Transition Milestones
    # -------------------------------------------------------------------------
    INITIAL_LOAD_PCT              =   5
    MAX_PROGRESS_PCT              = 100
    BOOT_UNLOAD_FRAME             =   4
    BOOT_MOUNT_FRAME              =  24
    BOOT_DONE_FRAME               =  36
    TRANSITION_UNLOAD_FRAME       =   4
    TRANSITION_MOUNT_FRAME_FAST   =   9
    TRANSITION_MOUNT_FRAME_NORMAL =  22
    TRANSITION_DONE_FRAME_FAST    =  15
    TRANSITION_DONE_FRAME_INITIAL = 110
    TRANSITION_DONE_FRAME_NORMAL  =  44
    LOAD_PHASE_UNLOAD             =   0
    LOAD_PHASE_MOUNTING           =   1
    LOAD_PHASE_MOUNTED            =   2
    LOAD_PHASE_SETTLING           =   3
    LOAD_PCT_PRE_UNLOAD           =  20
    LOAD_PCT_AT_UNLOAD            =  22
    LOAD_PCT_MOUNT_SPAN           =  42
    LOAD_PCT_AT_MOUNT             =  68
    LOAD_PCT_POST_SPAN            =  32

    # -------------------------------------------------------------------------
    # Boot & Loading Screen Layout Geometry
    # -------------------------------------------------------------------------
    BOOT_TITLE_W           =     306
    BOOT_TITLE_H           =     180
    BOOT_TITLE_X_OFFSET    =      -6
    BOOT_TITLE_Y           =      44
    BOOT_LOGO_W            =     196
    BOOT_LOGO_H            =     140
    BOOT_LOGO_X_OFFSET     =      11
    BOOT_LOGO_Y            =     254
    LOAD_BAR_W             =     384
    LOAD_BAR_H             =      14
    LOAD_BAR_Y             =     356
    LOAD_BAR_BORDER_PAD    =       3
    LOAD_BAR_INSET         =       2
    LOAD_BAR_SHEEN_H       =       3
    LOAD_BOB_FREQ          = 3.8_f32
    LOAD_BOB_AMP           = 2.5_f32
    LOAD_HUB_ICON_W        =     168
    LOAD_HUB_ICON_H        =     120
    LOAD_HUB_ICON_X_OFFSET =       9
    LOAD_HUB_ICON_GAP_Y    =      10
    LOAD_TRACK_ICON_SIZE   =     128
    LOAD_TRACK_ICON_GAP_Y  =       4
    LOAD_MAX_SOUP_CELL     =       3

    # -------------------------------------------------------------------------
    # Center Hand Reticle & Pause / Options Menu Layout
    # -------------------------------------------------------------------------
    HAND_ICON_X         =        300
    HAND_ICON_Y         =        204
    HAND_ICON_SIZE      =         40
    HAND_MIN_DRAW_ALPHA =          4
    HAND_ACTIVE_ALPHA   =        235
    HAND_FADE_RATE      = 1200.0_f32

    PAUSE_SHEET_COLS      =   2
    PAUSE_SHEET_ROWS      =   3
    SOUPS_SHEET_COLS      =   2
    SOUPS_SHEET_ROWS      =   2
    PAUSE_MENU_ITEMS      =   3
    BTN_CELL_RESUME       =   0
    BTN_CELL_OPTIONS      =   1
    BTN_CELL_QUIT         =   3
    BTN_CELL_BACK         =   4
    BTN_CELL_CURSOR       =   5
    PAUSE_CURSOR_OFFSET_X = -42
    PAUSE_CURSOR_OFFSET_Y =   4
    PAUSE_CURSOR_W        =  34
    PAUSE_CURSOR_INSET_H  =   8

    PAUSE_BG_X          = 162
    PAUSE_BG_Y          =  16
    PAUSE_BG_W          = 316
    PAUSE_BG_H          = 416
    PAUSE_TITLE_X       = 198
    PAUSE_TITLE_Y       =  38
    PAUSE_TITLE_W       = 244
    PAUSE_TITLE_H       = 144
    PAUSE_BTN_X         = 236
    PAUSE_BTN_W         = 168
    PAUSE_BTN_H         =  44
    PAUSE_BTN_RESUME_Y  = 206
    PAUSE_BTN_OPTIONS_Y = 266
    PAUSE_BTN_QUIT_Y    = 326

    OPTIONS_BG_X          =  92
    OPTIONS_BG_Y          =  86
    OPTIONS_BG_W          = 456
    OPTIONS_BG_H          = 276
    OPTIONS_CURSOR_X      = 112
    OPTIONS_CURSOR_W      =  26
    OPTIONS_CURSOR_H      =  28
    OPTIONS_LABEL_CX      = 212
    OPTIONS_FONT_SIZE     =  16
    OPTIONS_RULER_X       = 296
    OPTIONS_RULER_W       = 208
    OPTIONS_RULER_H       =  86
    OPTIONS_SLIDER_BASE_X = 318
    OPTIONS_SLIDER_SPAN_X = 144
    OPTIONS_HAND_W        =  74
    OPTIONS_HAND_H        =  65
    OPTIONS_VOL_CURSOR_Y  = 122
    OPTIONS_VOL_LABEL_Y   = 120
    OPTIONS_VOL_VALUE_Y   = 141
    OPTIONS_VOL_RULER_Y   = 108
    OPTIONS_VOL_HAND_Y    = 114
    OPTIONS_SENS_CURSOR_Y = 208
    OPTIONS_SENS_LABEL_Y  = 206
    OPTIONS_SENS_VALUE_Y  = 227
    OPTIONS_SENS_RULER_Y  = 194
    OPTIONS_SENS_HAND_Y   = 200
    OPTIONS_BACK_X        = 260
    OPTIONS_BACK_Y        = 308
    OPTIONS_BACK_W        = 120
    OPTIONS_BACK_H        =  44

    # -------------------------------------------------------------------------
    # RoomBase Flash, TitleCard, Sprite Billboard, Fog & Proximity Zone Defaults
    # -------------------------------------------------------------------------
    DEFAULT_EXTRA_COLLIDERS =        32
    MAX_ALPHA_U8_I32        =       255
    MAX_ALPHA_F32           = 255.0_f32
    VISIBLE_ALPHA_EPSILON   =  0.01_f32

    DEFAULT_FOG_START     =  2.0_f32
    DEFAULT_FOG_END       = 20.0_f32
    ENTRY_FLASH_FADE_RATE = 2.85_f32
    EXIT_ARM_DELAY_SEC    = 0.35_f32

    TC_PEEK_FADE_RATE   =   3.4_f32
    TC_DELAY_SEC        =  0.25_f32
    TC_FADE_IN_END_SEC  =  1.25_f32
    TC_HOLD_END_SEC     =  5.25_f32
    TC_FADE_OUT_END_SEC =  6.25_f32
    TC_MAX_ALPHA        = 245.0_f32
    TC_DEFAULT_TEX_W    =       256
    TC_DEFAULT_TEX_H    =        64
    TC_DRAW_W           =       256
    TC_MIN_DRAW_H       =        48
    TC_MAX_DRAW_H       =       160
    TC_MARGIN_PX        =        16

    BILLBOARD_MODE_FIXED_WALL =        0
    BILLBOARD_MODE_FULL_VIEW  =        1
    BILLBOARD_MODE_Y_LOCKED   =        2
    SPRITE_PHASE_STEP         = 0.37_f32
    SPRITE_OPAQUE_THRESHOLD   =      250

    ZONE_DEFAULT_FADE_TIME    =  0.5_f32
    ZONE_MIN_FADE_TIME        = 0.05_f32
    ZONE_FAST_FADE_SPEED      =  4.0_f32
    ZONE_DEFAULT_X            =      180
    ZONE_DEFAULT_Y            =      110
    ZONE_DEFAULT_W            =      280
    ZONE_DEFAULT_H            =      220
    ZONE_DEFAULT_TX           =      120
    ZONE_DEFAULT_TY           =      180
    ZONE_DEFAULT_TW           =      400
    ZONE_DEFAULT_TH           =      100
    ZONE_DEFAULT_FONT_SIZE    =       16
    ZONE_MIN_FONT_SIZE        =        8
    ZONE_MAX_FONT_SIZE        =       64
    ZONE_MIN_WRAP_WIDTH       =       32
    ZONE_MIN_SPACE_WIDTH      =        3
    ZONE_FALLBACK_SPACE_WIDTH =        4

    CARD_TITLE_INSET_W        =   8
    CARD_TITLE_Y_MULTI_LINE   =   8
    CARD_TITLE_Y_SINGLE_LINE  =  11
    CARD_TITLE_LINE_PAD       =   4
    CARD_BODY_TOP_MULTI_TITLE =  58
    CARD_BODY_TOP_SINGLE      =  46
    CARD_BODY_BOTTOM_PAD      =  10
    CARD_BODY_CENTER_NUDGE_Y  =   2
    TEXT_HALO_ALPHA_SCALE     = 210
    TEXT_OUTLINE_ALPHA_SCALE  = 235
    FALLBACK_LINE_GAP         =   2
  end
end
