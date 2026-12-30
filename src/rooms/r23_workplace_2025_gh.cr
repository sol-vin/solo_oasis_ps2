# AUTO-GENERATED COV1 ROOM OVERLAY: [R23] workplace-2025-gh
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r23_workplace_2025_gh_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::WorkplaceLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::WORKPLACE_2025_GH,
      "r23_workplace_2025_gh",
      Vector3.new(3.25_f32, -2.0_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    add_sprite("sp00.cbt", 0.0_f32, -3.68065_f32, 0.0_f32, 0.875_f32, 2.625_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_zone(SoloOasis::WorldIds::ZONE_TRIGGER_BASE, "ov0.cbt", "", "", "", "", 0.5_f32, 20, 17, 179, 179, 180, 110, 280, 220, 120, 180, 400, 100, 16, TextAlign::Center, false)
    @logic = SoloOasis::WorkplaceLogic.new(self)
    start_music!
    debug_puts "[ROOM] MOUNTED R23 workplace-2025-gh"
  end

  def update_room(dt : Float32) : Nil
    if lg = @logic
      lg.step(dt)
    end
    nil
  end

  def draw_2d_before_hud : Nil
    if lg = @logic
      lg.draw_2d_extra
    end
    nil
  end

  def on_exit : Nil
    if lg = @logic
      lg.on_exit
    end
    @logic = nil
    debug_puts "[ROOM] UNLOADED R23 workplace-2025-gh"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
