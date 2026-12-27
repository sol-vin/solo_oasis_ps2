# AUTO-GENERATED COV1 ROOM OVERLAY: [R31] credits
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/veggie_and_finale"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::CreditsLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      31,
      "r31_credits",
      Vector3.new(-0.00737_f32, -9.5_f32, 0.0_f32),
      1.5708_f32,
      -1,
      false,
      "music.cas",
      false
    )
    @logic = nil
  end

  def enter
    @logic = SoloOasis::CreditsLogic.new(self)
    start_music!
    debug_puts "[ROOM] MOUNTED R31 credits"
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
    debug_puts "[ROOM] UNLOADED R31 credits"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
