# Shared GC-Managed Host <-> COV1 Overlay Game State & Progression Rules
# Passed directly as a typed `SoloOasis::GameState` object to `Citrine::Overlay.load(ovl_path, @game)`
# and rooted automatically by the Citrine PS2 runtime across all room transitions.

require "citrine"

module SoloOasis
  TRACK_HUB      = 0
  TRACK_BEEF     = 1
  TRACK_CHICKEN  = 2
  TRACK_VEGGIE   = 3
  TRACK_MUSHROOM = 4

  class GameState
    # Persistent Soup Track Progress Flags
    property has_beef : Bool
    property has_chicken : Bool
    property has_veggie : Bool
    property has_mushroom : Bool

    # Active Room & Transition Request (-1 = stay, 0..31 = transition via Loading Screen)
    property current_room : Int32
    property next_room : Int32

    # Live Per-Frame HUD, Settings & Telemetry Channels
    property hand_alpha : Int32
    property look_sensitivity : Float32
    property master_volume_pct : Int32
    property music_duck_pct : Int32
    property hide_titlecard : Bool
    @player_x : Float32
    @player_y : Float32
    @player_z : Float32
    property room_frames : Int32
    property auto_tour : Int32
    property play_footstep : Bool
    property paused : Bool
    property dt : Float32
    property stream_seconds : Float32
    property transitions : Int32

    def initialize
      @has_beef = false
      @has_chicken = false
      @has_veggie = false
      @has_mushroom = false
      @current_room = 0
      @next_room = -1
      @hand_alpha = 0
      @look_sensitivity = 2.65_f32
      @master_volume_pct = 85
      @music_duck_pct = 100
      @hide_titlecard = false
      @player_x = 0.0_f32
      @player_y = 0.0_f32
      @player_z = 0.0_f32
      @room_frames = 0
      @auto_tour = 0
      @play_footstep = false
      @paused = false
      @dt = 0.016667_f32
      @stream_seconds = 0.0_f32
      @transitions = 0
    end

    def player_pos : Vector3
      Vector3.new(@player_x, @player_y, @player_z)
    end

    def player_pos=(v : Vector3) : Vector3
      @player_x = v.x
      @player_y = v.y
      @player_z = v.z
      v
    end

    def mushroom_unlocked? : Bool
      @has_beef && @has_chicken && @has_veggie
    end

    # Exact sequential room progression matching all 32 `soupjam_2026` `.tscn` `next_room` links:
    # - Beef (1..9) -> 0
    # - Chicken (10..22) -> 0
    # - Veggie (23..29) -> 0
    # - Mushroom Finale (30 -> 31 -> 0)
    def self.next_room_for(room_id : Int32) : Int32
      if room_id >= 1 && room_id <= 8
        room_id + 1
      elsif room_id == 9
        0
      elsif room_id >= 10 && room_id <= 21
        room_id + 1
      elsif room_id == 22
        0
      elsif room_id >= 23 && room_id <= 28
        room_id + 1
      elsif room_id == 29
        0
      elsif room_id == 30
        31
      else
        0
      end
    end
  end

  # Unified DualShock 2 control mapping across Host UI and all 32 room overlays:
  # - Analog Sticks : Move (Left Stick) & Look (Right Stick)
  # - D-Pad         : Move Forward/Back & Turn Left/Right (Up/Down/Left/Right in UI)
  # - Show Room Card: Circle, Triangle, R2, L2, Select, L3, R3
  # - Pause         : Start
  # - Interact      : All other buttons (Cross, Square, L1, R1)
  module Controls
    def self.show_room_card_down? : Bool
      Citrine.button_down?(0, Button::Circle) || Citrine.button_down?(1, Button::Circle) ||
        Citrine.button_down?(0, Button::Triangle) || Citrine.button_down?(1, Button::Triangle) ||
        Citrine.button_down?(0, Button::R2) || Citrine.button_down?(1, Button::R2) ||
        Citrine.button_down?(0, Button::L2) || Citrine.button_down?(1, Button::L2) ||
        Citrine.button_down?(0, Button::Select) || Citrine.button_down?(1, Button::Select) ||
        Citrine.button_down?(0, Button::L3) || Citrine.button_down?(1, Button::L3) ||
        Citrine.button_down?(0, Button::R3) || Citrine.button_down?(1, Button::R3)
    end

    def self.interact_pressed? : Bool
      Citrine.button_pressed?(0, Button::Cross) || Citrine.button_pressed?(1, Button::Cross) ||
        Citrine.button_pressed?(0, Button::Square) || Citrine.button_pressed?(1, Button::Square) ||
        Citrine.button_pressed?(0, Button::L1) || Citrine.button_pressed?(1, Button::L1) ||
        Citrine.button_pressed?(0, Button::R1) || Citrine.button_pressed?(1, Button::R1)
    end

    def self.interact_down? : Bool
      Citrine.button_down?(0, Button::Cross) || Citrine.button_down?(1, Button::Cross) ||
        Citrine.button_down?(0, Button::Square) || Citrine.button_down?(1, Button::Square) ||
        Citrine.button_down?(0, Button::L1) || Citrine.button_down?(1, Button::L1) ||
        Citrine.button_down?(0, Button::R1) || Citrine.button_down?(1, Button::R1)
    end
  end
end
