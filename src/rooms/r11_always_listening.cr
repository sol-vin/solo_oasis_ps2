# AUTO-GENERATED COV1 ROOM OVERLAY: [R11] always_listening
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r11_always_listening_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::AlwaysListeningLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::ALWAYS_LISTENING,
      "r11_always_listening",
      Vector3.new(13.0_f32, -2.0_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    @clear_color = SoloOasis::Palette::DARK_ROOM_FOG_BLACK
    enable_fog!(SoloOasis::Palette::DARK_ROOM_FOG_BLACK, SoloOasis::AlwaysListeningItems::FOG_START_DIST, SoloOasis::AlwaysListeningItems::FOG_END_DIST)
    add_sprite("sp00.cbt", 0.0_f32, -3.94575_f32, 0.0_f32, 5.0_f32, 3.57_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_zone(SoloOasis::WorldIds::ZONE_TRIGGER_BASE, "ov0.cbt", "", "", "", "", 0.5_f32, 169, 148, 118, 118, 180, 110, 280, 220, 120, 180, 400, 100, 16, TextAlign::Center, false)
    @logic = SoloOasis::AlwaysListeningLogic.new(self)
    start_music!
    debug_puts "[ROOM] MOUNTED R11 always_listening"
  end

  def update_room(dt : Float32) : Nil
    if lg = @logic
      lg.step(dt)
    end
    nil
  end

  def draw_3d_extra : Nil
    if lg = @logic
      lg.draw_3d_extra
    end
    nil
  end

  def on_exit : Nil
    if lg = @logic
      lg.on_exit
    end
    @logic = nil
    debug_puts "[ROOM] UNLOADED R11 always_listening"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
