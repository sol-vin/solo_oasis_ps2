# Shared Compile-Time + Runtime Room, Trigger, Portal, Prop & Sprite Registry
# Imported by `tools/build_assets.cr`, `tools/generate_rooms.cr`, `src/shared/room_base.cr`,
# and all 23 `src/logic/rXX_*_logic.cr` modules so baked `world.ccol` IDs and game logic
# always share descriptive symbolic constants instead of magic integers like `103`, `50`, or `10`.

module SoloOasis
  # Soup Track Identifiers
  module Tracks
    HUB      = 0
    BEEF     = 1
    CHICKEN  = 2
    VEGGIE   = 3
    MUSHROOM = 4
  end

  # Canonical Room Indices across all 32 `COV1` Overlays (`R00` .. `R31`)
  module Rooms
    NONE                 = -1
    STARTING_ROOM        =  0
    UNKNOWN_CALLER       =  1
    DUNGEON_1            =  2
    FLYAWAY              =  3
    PINEAPPLE            =  4
    SAD_CACTUS           =  5
    TOPPLE               =  6
    SPACE_ROOM           =  7
    DUNGEON_2            =  8
    SATAN                =  9
    A_SUNDAY_DRIVE       = 10
    ALWAYS_LISTENING     = 11
    SKULL                = 12
    CRYSTAL              = 13
    GHOST_ROOM           = 14
    MEDIEVAL             = 15
    ARCHITECT            = 16
    READY                = 17
    BATHROOM             = 18
    HELICOPTER           = 19
    MARBLE_WOLF          = 20
    FLATGRASS            = 21
    WRATHS_ROOM          = 22
    WORKPLACE_2025_GH    = 23
    ERROR                = 24
    HOW_TO_STRIP_BABY    = 25
    I_MAKE_A_GOOD_SOUP   = 26
    TWELVE_HOURS_SCENE   = 27
    TRAIN                = 28
    THE_BUNS             = 29
    THE_PRESS_CONFERENCE = 30
    CREDITS              = 31

    COUNT      = 32
    LAST_INDEX = 31

    # First & Final Rooms of Each Soup Track
    FIRST_BEEF     = UNKNOWN_CALLER
    FINAL_BEEF     = SATAN
    FIRST_CHICKEN  = A_SUNDAY_DRIVE
    FINAL_CHICKEN  = WRATHS_ROOM
    FIRST_VEGGIE   = WORKPLACE_2025_GH
    FINAL_VEGGIE   = THE_BUNS
    FIRST_MUSHROOM = THE_PRESS_CONFERENCE
    FINAL_MUSHROOM = CREDITS
  end

  # Global `.ccol` `user_id` Namespace Bands Baked by `tools/build_assets.cr`
  module WorldIds
    NONE               =  -1
    SOLID_WORLD        =   0 # Non-interactive solid floors, walls & props
    EXIT_WALL_TRIGGER  =   1 # Outer room boundary exit triggers in rooms R01..R31
    ZONE_TRIGGER_BASE  =  10 # Area3D proximity cards, voice zones & hazard volumes (`10..49`)
    INTERACT_PROP_BASE =  50 # Clickable / focusable `LAYER_INTERACT` props (`50..99+`)
    DYNAMIC_BODY_BASE  = 100 # Runtime dynamic rigid bodies & hub soup portals (`100..`)
  end

  # ===========================================================================
  # Per-Room Named Item, Trigger, Portal & Sprite Constants
  # ===========================================================================

  # R00: `starting_room` — Apartment Hub Notecard Zones, Soup Bowl Sprites & Soup Portals
  module StartingRoomItems
    SPRITE_BEEF_BOWL     = 0
    SPRITE_CHICKEN_BOWL  = 1
    SPRITE_VEGGIE_BOWL   = 2
    SPRITE_MUSHROOM_BOWL = 3

    ZONE_BEEF_CARD     = 11
    ZONE_CHICKEN_CARD  = 12
    ZONE_VEGGIE_CARD   = 13
    ZONE_MUSHROOM_CARD = 14

    PORTAL_BEEF_SOUP     = 101
    PORTAL_CHICKEN_SOUP  = 102
    PORTAL_VEGGIE_SOUP   = 103
    PORTAL_MUSHROOM_SOUP = 104

    PORTAL_ARM_DELAY_SEC = 0.45_f32
  end

  # R01: `unknown_caller` — Payphone Receiver & 23 On-Demand SPU2 Telephone Slots
  module UnknownCallerItems
    PROP_PAYPHONE_RECEIVER = 50

    DIAL_GRID_COLS      =  3
    DIAL_GRID_ROWS      =  4
    DIAL_GRID_KEY_COUNT = 12
    DIAL_KEY_HANGUP     = 12
    TOTAL_KEY_RECTS     = 13
    DEFAULT_FOCUS_KEY   =  4 # Center '5' key
    MAX_DIAL_DIGITS     = 11
    MIN_HASH_DIGITS     =  7
    DTMF_TONE_MASK      =  3

    CALL_STAR_67         =  0
    CALL_STAR_69         =  1
    CALL_CREEP_2733487   =  2
    CALL_CRYSTAL_2797825 =  3
    CALL_DUNGEON_2874527 =  4
    CALL_4839333         =  5
    CALL_5237483         =  6
    CALL_5558689         =  7
    CALL_5558986         =  8
    CALL_8432867         =  9
    CALL_8436397         = 10
    CALL_8436666         = 11
    CALL_8438775         = 12
    CALL_CACTUS_8664298  = 13
    CALL_8687867         = 14
    CALL_7667474         = 15
    CALL_SECRET_174663   = 16
    CALL_5707025         = 17
    CALL_EMERGENCY_911   = 18
    CALL_3621            = 19
    CALL_WRONG_NUMBER_A  = 20
    CALL_WRONG_NUMBER_B  = 21
    CALL_BUSY_SIGNAL     = 22
    CALL_UNRESOLVED      = -1
  end

  # R02: `dungeon1` — Blinking Dark Eyes & 72 Cursed Un-pickable Weapons
  module Dungeon1Items
    PROP_CURSED_WEAPON_FIRST =        50
    CUP_SFX_COUNT            =         8
    FAILURE_MESSAGE_COUNT    =        11
    MAX_LOG_LINES            =         7
    EYE_SHEET_COLS           =         7
    EYE_SHEET_ROWS           =         1
    EYE_CLOSED_FRAME         =         6
    EYE_CYCLE_STEPS          =        31
    YLOCKED_YAW_SENTINEL     = 500.0_f32
  end

  # R03: `flyaway` — 64-Bird Autonomous Flock & First-Person Hands
  module FlyawayItems
    MAX_BIRDS        = 64
    BIRD_SHEET_COLS  =  8
    BIRD_SHEET_ROWS  =  4
    HANDS_SHEET_COLS =  4
    HANDS_SHEET_ROWS =  2

    HAND_FRAME_IDLE     = 0
    HAND_FRAME_READY    = 1
    HAND_FRAME_REACHING = 2
    HAND_FRAME_HOLDING  = 3
    HAND_FRAME_DROP_0   = 4

    enum BirdState : UInt8
      Idle      = 0
      Walk      = 1
      Peck      = 2
      Flee      = 3
      Takeoff   = 4
      FlyAscend = 5
      FlyGlide  = 6
      Grabbing  = 7
      Held      = 8
    end
  end

  # R04: `pineapple` — Frozen Mid-Air Pine-Tree Apples & Rigid-Body Physics Throw
  module PineappleItems
    DYNAMIC_APPLE_FIRST = 100
    APPLE_POOL_CAPACITY =  28
  end

  # R05: `sad_cactus` — Cactus Thorns Hazard Zone, Tumbleweed Curve & Reincarnation Screen
  module SadCactusItems
    TRIGGER_CACTUS_THORNS = 10
    INITIAL_PLAYER_HP     = 10
    DEATH_SCORE_TEXT      = "Your Score: 8,664,298"
  end

  # R06: `topple` — Twisting 3D Chessboard & 13 Orbit-Spinning Hovering Pawns
  module ToppleItems
    PROP_HOVERING_PAWN_FIRST = 50
    POEM_LINE_COUNT          =  5
  end

  # R07: `space_room` — Animated Sun, 4 Nested Orbital Planets & Falling Star Emitter
  module SpaceRoomItems
    STAR_PARTICLE_CAPACITY = 140
    SUN_SHEET_COLS         =   5
    SUN_SHEET_ROWS         =   4
    SUN_FRAME_COUNT        =  20
  end

  # R08: `dungeon2` — 85 Clickable Treasures & Rainbow `$2,874,527` Jackpot Counter
  module Dungeon2Items
    PROP_TREASURE_FIRST   =        50
    COIN_SFX_COUNT        =         8
    JACKPOT_TOTAL_DOLLARS = 2_874_527
    HEIGHT_FOG_Y_START    =   1.0_f32
    HEIGHT_FOG_Y_END      =  11.5_f32
  end

  # R11: `always_listening` — Atmospheric 3D Particle Field
  module AlwaysListeningItems
    PARTICLE_CAPACITY =      112
    FOG_START_DIST    =  2.0_f32
    FOG_END_DIST      = 16.0_f32
  end

  # R12: `skull` — 4-State Lip-Synced Quest Machine & Hidden Vape Collectible
  module SkullItems
    TRIGGER_SKULL_ALTAR = 10
    PROP_HIDDEN_VAPE    = 50
    BRAIN_SHEET_COLS    =  4
    BRAIN_SHEET_ROWS    =  2
    BRAIN_FRAME_COUNT   =  7

    enum QuestState : UInt8
      Attention  = 0
      GiveQuest  = 1
      CheckQuest = 2
      Completed  = 3
    end
  end

  # R13: `crystal` — Proximity Popup Terminal with 12 Invertible Animated Windows
  module CrystalItems
    TRIGGER_TERMINAL_POPUP = 10
    WINDOW_SLOT_COUNT      = 12
    SLOT_SHARDS_BANNER     = 11

    SHEET_KIND_SMALL = 0
    SHEET_KIND_TALL  = 1
    SHEET_KIND_WIDE  = 2
  end

  # R14: `ghost_room` — Proximity Ghost Alpha Fade & Unfogged Moon Billboard
  module GhostRoomItems
    TRIGGER_GHOST_PROXIMITY =       10
    SPRITE_GHOST            =        0
    SPRITE_MOON_UNFOGGED    =        1
    FOG_START_DIST          =  1.5_f32
    FOG_END_DIST            = 14.0_f32
  end

  # R16: `architect` — Lighter Hand HUD & Voiceover Zone
  module ArchitectItems
    TRIGGER_LIGHTER_VOICE_ZONE =        10
    DEFAULT_VO_COUNT           =         8
    DEFAULT_REPEAT_DELAY_SEC   =   3.0_f32
    HAND_DRAW_X                =       492
    HAND_DRAW_W                =       148
    HAND_DRAW_H                =       248
    HAND_SLIDE_HEIGHT_PX       = 244.0_f32
  end

  # R18: `bathroom` — Yummers Hand HUD & Voiceover Zone
  module BathroomItems
    TRIGGER_YUMMERS_VOICE_ZONE =        10
    DEFAULT_VO_COUNT           =         8
    DEFAULT_REPEAT_DELAY_SEC   =   5.0_f32
    HAND_DRAW_X                =       388
    HAND_DRAW_W                =       224
    HAND_DRAW_H                =       214
    HAND_SLIDE_HEIGHT_PX       = 210.0_f32
  end

  # R19: `helicopter` — 50 Depth-Sorted Translucent Sea-of-Clouds Below Vibrating Cockpit
  module HelicopterItems
    CLOUD_COUNT = 50
  end

  # R20: `marblewolf` — Jumping Bridge, Rolling Marble & Capsule Rainbow Credits Zone
  module MarbleWolfItems
    TRIGGER_CAPSULE_CREDITS_ZONE = 10
  end

  # R21: `flatgrass` — Distance Fog Constants
  module FlatgrassItems
    FOG_START_DIST =  3.0_f32
    FOG_END_DIST   = 38.0_f32
  end

  # R23: `workplace-2025-gh` — 5-Frame CRT Static Grain Overlay
  module WorkplaceItems
    STATIC_SHEET_COLS  =        4
    STATIC_SHEET_ROWS  =        2
    STATIC_FRAME_COUNT =        5
    FRAME_DURATION_SEC = 0.06_f32
  end

  # R26: `i_make_a_good_soup` — Potato Pete Proximity Voice Trigger
  module GoodSoupItems
    TRIGGER_POTATO_PETE_ZONE =  10
    ZONE_HAND_ALPHA          = 225
  end

  # R30: `the_press_conference` — Long-Form Stage Show Constants
  module PressConferenceItems
    TRUMP_SHEET_COLS = 4
    TRUMP_SHEET_ROWS = 4
    TRUMP_MAX_FRAME  = 9
  end

  # ===========================================================================
  # Typed Runtime Room Item Registry (`RoomBase#registry`)
  # ===========================================================================
  enum RoomItemKind : UInt8
    Portal        = 0
    ProximityZone = 1
    HazardTrigger = 2
    InteractProp  = 3
    Collectible   = 4
    DynamicBody   = 5
  end

  struct RegisteredRoomItem
    property id : Int32
    property kind : RoomItemKind
    property name : String
    property value : Int32
    property enabled : Bool
    property collected : Bool

    def initialize(
      @id : Int32,
      @kind : RoomItemKind,
      @name : String,
      @value : Int32 = 0,
      @enabled : Bool = true,
      @collected : Bool = false,
    )
    end

    def interactable? : Bool
      @enabled && !@collected && (@kind == RoomItemKind::InteractProp || @kind == RoomItemKind::Collectible)
    end
  end

  # Per-room item & trigger registry mapping baked `world.ccol` `user_id`s to semantic descriptors.
  class RoomItemRegistry
    getter items : Array(RegisteredRoomItem)

    def initialize
      @items = [] of RegisteredRoomItem
    end

    def register(
      id : Int32,
      kind : RoomItemKind,
      name : String,
      value : Int32 = 0,
      enabled : Bool = true,
    ) : Int32
      idx = find_index(id)
      entry = RegisteredRoomItem.new(id, kind, name, value, enabled, false)
      if idx >= 0
        @items[idx] = entry
        idx
      else
        new_idx = @items.size
        @items << entry
        new_idx
      end
    end

    def register_portal(id : Int32, target_room : Int32, name : String, enabled : Bool = true) : Int32
      register(id, RoomItemKind::Portal, name, target_room, enabled)
    end

    def register_zone(id : Int32, name : String, hazard : Bool = false, enabled : Bool = true) : Int32
      register(id, hazard ? RoomItemKind::HazardTrigger : RoomItemKind::ProximityZone, name, 0, enabled)
    end

    def register_interact_prop(id : Int32, name : String, value : Int32 = 0, enabled : Bool = true) : Int32
      register(id, RoomItemKind::InteractProp, name, value, enabled)
    end

    def register_collectible(id : Int32, name : String, value : Int32 = 0, enabled : Bool = true) : Int32
      register(id, RoomItemKind::Collectible, name, value, enabled)
    end

    def register_dynamic_body(id : Int32, name : String, enabled : Bool = true) : Int32
      register(id, RoomItemKind::DynamicBody, name, 0, enabled)
    end

    def find_index(id : Int32) : Int32
      i = 0
      while i < @items.size
        return i if @items[i].id == id
        i += 1
      end
      -1
    end

    def set_enabled(id : Int32, enabled : Bool) : Nil
      idx = find_index(id)
      if idx >= 0
        it = @items[idx]
        it.enabled = enabled
        @items[idx] = it
      end
      nil
    end

    def enabled?(id : Int32) : Bool
      idx = find_index(id)
      idx >= 0 ? @items[idx].enabled : false
    end

    def interactable?(id : Int32) : Bool
      return false if id < 0
      idx = find_index(id)
      if idx >= 0
        @items[idx].interactable?
      else
        id >= WorldIds::INTERACT_PROP_BASE
      end
    end

    def mark_collected!(id : Int32) : Int32
      idx = find_index(id)
      return 0 if idx < 0
      it = @items[idx]
      return 0 if it.collected || !it.enabled
      it.collected = true
      @items[idx] = it
      it.value
    end

    # Resolves the destination room for an enabled `Portal` item matching `id` (or `Rooms::NONE`).
    def portal_target_for(id : Int32) : Int32
      idx = find_index(id)
      return Rooms::NONE if idx < 0
      it = @items[idx]
      (it.kind == RoomItemKind::Portal && it.enabled) ? it.value : Rooms::NONE
    end
  end
end
