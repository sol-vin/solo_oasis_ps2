# AUTO-GENERATED COV1 ROOM OVERLAY: [R26] i_make_a_good_soup
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/veggie_and_finale"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::GoodSoupLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      26,
      "r26_i_make_a_good_soup",
      Vector3.new(4.875_f32, -0.65_f32, 0.0_f32),
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    add_sprite("sp00.cbt", 0.0_f32, -1.64857_f32, 0.0_f32, 3.2_f32, 4.1_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    add_zone(10, "ov0.cbt", "", "", "", "", 0.5_f32, 57, 138, 177, 172, 180, 110, 280, 220, 120, 180, 400, 100, 16, 1, false)
    @logic = SoloOasis::GoodSoupLogic.new(self)
    start_music!
    debug_puts "[ROOM] MOUNTED R26 i_make_a_good_soup"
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
    debug_puts "[ROOM] UNLOADED R26 i_make_a_good_soup"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
