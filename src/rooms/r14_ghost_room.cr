# AUTO-GENERATED COV1 ROOM OVERLAY: [R14] ghost_room
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r14_ghost_room_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::GhostRoomLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::GHOST_ROOM,
      "r14_ghost_room",
      Vector3.new(8.125_f32, -2.0_f32, 0.0_f32),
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
    enable_fog!(SoloOasis::Palette::DARK_ROOM_FOG_BLACK, SoloOasis::GhostRoomItems::FOG_START_DIST, SoloOasis::GhostRoomItems::FOG_END_DIST)
    @unfogged_sprite_idx = SoloOasis::GhostRoomItems::SPRITE_MOON_UNFOGGED
    add_sprite("sp00.cbt", 0.0_f32, -3.2898_f32, 0.0_f32, 2.2_f32, 3.6_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", 0.0_f32, 15.0911_f32, 0.0_f32, 5.0_f32, 5.0_f32, SoloOasis::Config::BILLBOARD_MODE_FULL_VIEW, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_zone(SoloOasis::WorldIds::ZONE_TRIGGER_BASE, "", "", "", "zs0.vag", "zs1.vag", 0.5_f32, 180, 110, 280, 220, 180, 110, 280, 220, 120, 180, 400, 100, 16, TextAlign::Center, false)
    @logic = SoloOasis::GhostRoomLogic.new(self)
    start_music!
    debug_puts "[ROOM] MOUNTED R14 ghost_room"
  end

  def update_room(dt : Float32) : Nil
    if lg = @logic
      lg.step(dt)
    end
    nil
  end

  def on_exit : Nil
    if lg = @logic
      lg.on_exit
    end
    @logic = nil
    debug_puts "[ROOM] UNLOADED R14 ghost_room"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
