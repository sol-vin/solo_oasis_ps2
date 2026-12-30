# AUTO-GENERATED COV1 ROOM OVERLAY: [R01] unknown_caller
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r01_unknown_caller_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::UnknownCallerLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::UNKNOWN_CALLER,
      "r01_unknown_caller",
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
    add_sprite("sp00.cbt", 0.0_f32, -3.80435_f32, 0.0_f32, 1.02_f32, 2.82_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    lg = SoloOasis::UnknownCallerLogic.new(self)
    lg.set_key_rect(0, 0.05038_f32, 0.02153_f32, 0.26196_f32, 0.20157_f32)
    lg.set_key_rect(1, 0.38035_f32, 0.01957_f32, 0.25693_f32, 0.20548_f32)
    lg.set_key_rect(2, 0.70781_f32, 0.01957_f32, 0.25945_f32, 0.20352_f32)
    lg.set_key_rect(3, 0.05542_f32, 0.27984_f32, 0.25693_f32, 0.19961_f32)
    lg.set_key_rect(4, 0.38539_f32, 0.27984_f32, 0.25189_f32, 0.19765_f32)
    lg.set_key_rect(5, 0.70781_f32, 0.27593_f32, 0.25693_f32, 0.19765_f32)
    lg.set_key_rect(6, 0.06045_f32, 0.53425_f32, 0.25441_f32, 0.19374_f32)
    lg.set_key_rect(7, 0.38539_f32, 0.53033_f32, 0.24937_f32, 0.19961_f32)
    lg.set_key_rect(8, 0.71033_f32, 0.53229_f32, 0.25189_f32, 0.19569_f32)
    lg.set_key_rect(9, 0.07305_f32, 0.78278_f32, 0.24685_f32, 0.18787_f32)
    lg.set_key_rect(10, 0.39043_f32, 0.78278_f32, 0.24685_f32, 0.19178_f32)
    lg.set_key_rect(11, 0.71033_f32, 0.78278_f32, 0.24433_f32, 0.18591_f32)
    lg.set_key_rect(12, 0.94207_f32, 0.00391_f32, 0.04534_f32, 0.03523_f32)
    @logic = lg
    start_music!
    debug_puts "[ROOM] MOUNTED R01 unknown_caller"
  end

  def update_room(dt : Float32) : Nil
    if lg = @logic
      lg.step(dt)
    end
    nil
  end

  def draw_2d_after_hud : Nil
    if lg = @logic
      lg.draw_2d
    end
    nil
  end

  def on_exit : Nil
    if lg = @logic
      lg.on_exit
    end
    @logic = nil
    debug_puts "[ROOM] UNLOADED R01 unknown_caller"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
