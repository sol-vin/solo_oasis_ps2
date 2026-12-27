# AUTO-GENERATED COV1 ROOM OVERLAY: [R23] workplace-2025-gh
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/veggie_and_finale"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::WorkplaceLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      23,
      "r23_workplace_2025_gh",
      Vector3.new(3.25_f32, -2.0_f32, 0.0_f32),
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    add_sprite("sp00.cbt", 0.0_f32, -3.68065_f32, 0.0_f32, 0.875_f32, 2.625_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    add_zone(10, "ov0.cbt", "", "", "", "", 0.5_f32, 20, 17, 179, 179, 180, 110, 280, 220, 120, 180, 400, 100, 16, 1, false)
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
