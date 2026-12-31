# Shared GC-Managed Host <-> COV1 Overlay Game State & Progression Rules
# Passed directly as a typed `SoloOasis::GameState` object to `Citrine::Overlay.load(ovl_path, @game)`
# and rooted automatically by the Citrine PS2 runtime across all room transitions.

require "citrine"
require "citrine/fps"
require "./constants"
require "./room_registry"

module SoloOasis
  TRACK_HUB      = Tracks::HUB
  TRACK_BEEF     = Tracks::BEEF
  TRACK_CHICKEN  = Tracks::CHICKEN
  TRACK_VEGGIE   = Tracks::VEGGIE
  TRACK_MUSHROOM = Tracks::MUSHROOM

  annotation SoupTrackFlag
  end

  class GameState
    # Persistent Soup Track Progress Flags (reflected at compile time via `@[SoupTrackFlag]`)
    @[SoupTrackFlag("beef")]
    property has_beef : Bool = false

    @[SoupTrackFlag("chicken")]
    property has_chicken : Bool = false

    @[SoupTrackFlag("veggie")]
    property has_veggie : Bool = false

    @[SoupTrackFlag("mushroom")]
    property has_mushroom : Bool = false

    # Active Room & Transition Request (`Rooms::NONE` = stay, `0..31` = transition via Loading Screen)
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
      @current_room = Rooms::STARTING_ROOM
      @next_room = Rooms::NONE
      @hand_alpha = 0
      @look_sensitivity = Config::DEFAULT_LOOK_SENSITIVITY
      @master_volume_pct = Config::DEFAULT_MASTER_VOLUME_PCT
      @music_duck_pct = Config::FULL_VOLUME_PCT
      @hide_titlecard = false
      @player_x = 0.0_f32
      @player_y = 0.0_f32
      @player_z = 0.0_f32
      @room_frames = 0
      @auto_tour = 0
      @play_footstep = false
      @paused = false
      @dt = Config::DEFAULT_FRAME_DT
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

    macro emit_track_progress_helpers!
      def completed_track_count : Int32
        count = 0
        {% for iv in @type.instance_vars %}
          {% if iv.annotation(SoupTrackFlag) %}
            count += 1 if @{{ iv.name.id }}
          {% end %}
        {% end %}
        count
      end

      def reset_progress! : Nil
        {% for iv in @type.instance_vars %}
          {% if iv.annotation(SoupTrackFlag) && iv.has_default_value? %}
            @{{ iv.name.id }} = {{ iv.default_value }}
          {% end %}
        {% end %}
        nil
      end
    end

    emit_track_progress_helpers!

    # Exact sequential room progression matching all 32 `soupjam_2026` `.tscn` `next_room` links:
    # - Beef (`FIRST_BEEF..FINAL_BEEF`) -> `STARTING_ROOM`
    # - Chicken (`FIRST_CHICKEN..FINAL_CHICKEN`) -> `STARTING_ROOM`
    # - Veggie (`FIRST_VEGGIE..FINAL_VEGGIE`) -> `STARTING_ROOM`
    # - Mushroom Finale (`THE_PRESS_CONFERENCE -> CREDITS -> STARTING_ROOM`)
    def self.next_room_for(room_id : Int32) : Int32
      if room_id >= Rooms::FIRST_BEEF && room_id < Rooms::FINAL_BEEF
        room_id + 1
      elsif room_id == Rooms::FINAL_BEEF
        Rooms::STARTING_ROOM
      elsif room_id >= Rooms::FIRST_CHICKEN && room_id < Rooms::FINAL_CHICKEN
        room_id + 1
      elsif room_id == Rooms::FINAL_CHICKEN
        Rooms::STARTING_ROOM
      elsif room_id >= Rooms::FIRST_VEGGIE && room_id < Rooms::FINAL_VEGGIE
        room_id + 1
      elsif room_id == Rooms::FINAL_VEGGIE
        Rooms::STARTING_ROOM
      elsif room_id == Rooms::THE_PRESS_CONFERENCE
        Rooms::CREDITS
      else
        Rooms::STARTING_ROOM
      end
    end
  end

  # Unified DualShock 2 control mapping across Host UI and all 32 room overlays:
  # - Analog Sticks : Move (Left Stick) & Look (Right Stick)
  # - D-Pad         : Move Forward/Back & Turn Left/Right (Up/Down/Left/Right in UI)
  # - Show Room Card: Circle, Triangle, R2, L2, Select, L3, R3
  # - Pause         : Start
  # - Interact      : Cross, Square, L1, R1
  module Controls
    PAD_PORT_PRIMARY   = 0
    PAD_PORT_SECONDARY = 1

    def self.fps_bindings : Citrine::FPS::FPSBindings
      Citrine::FPS::FPSBindings.new(
        jump_button: Button::Triangle,
        crouch_button: Button::L2,
        sprint_button: Button::L3,
        primary_button_a: Button::Cross,
        primary_button_b: Button::Square,
        primary_button_c: Button::R1,
        secondary_button_a: Button::Circle,
        secondary_button_b: Button::Triangle,
        secondary_button_c: Button::R2,
        dpad_turn: true
      )
    end

    private def self.either_pad_down?(btn : Button) : Bool
      Citrine.button_down?(PAD_PORT_PRIMARY, btn) || Citrine.button_down?(PAD_PORT_SECONDARY, btn)
    end

    private def self.either_pad_pressed?(btn : Button) : Bool
      Citrine.button_pressed?(PAD_PORT_PRIMARY, btn) || Citrine.button_pressed?(PAD_PORT_SECONDARY, btn)
    end

    def self.show_room_card_down? : Bool
      either_pad_down?(Button::Circle) ||
        either_pad_down?(Button::Triangle) ||
        either_pad_down?(Button::R2) ||
        either_pad_down?(Button::L2) ||
        either_pad_down?(Button::Select) ||
        either_pad_down?(Button::L3) ||
        either_pad_down?(Button::R3)
    end

    def self.interact_pressed? : Bool
      either_pad_pressed?(Button::Cross) ||
        either_pad_pressed?(Button::Square) ||
        either_pad_pressed?(Button::L1) ||
        either_pad_pressed?(Button::R1)
    end

    def self.interact_down? : Bool
      either_pad_down?(Button::Cross) ||
        either_pad_down?(Button::Square) ||
        either_pad_down?(Button::L1) ||
        either_pad_down?(Button::R1)
    end
  end
end
