# AUTO-GENERATED COV1 ROOM OVERLAY: [R30] the_press_conference
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r30_the_press_conference_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::PressConferenceLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::THE_PRESS_CONFERENCE,
      "r30_the_press_conference",
      Vector3.new(5.7525_f32, -2.0_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "timeline.cas",
      false
    )
    @logic = nil
  end

  def enter
    add_sprite("sp00.cbt", -6.71098_f32, -4.31653_f32, 3.0e-5_f32, 1.94_f32, 2.47_f32, SoloOasis::Config::BILLBOARD_MODE_FIXED_WALL, 1.5708_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", -0.57897_f32, -3.5917_f32, 4.44841_f32, 4.8_f32, 2.95_f32, SoloOasis::Config::BILLBOARD_MODE_FIXED_WALL, -0.61544_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp01.cbt", -0.57897_f32, -3.5917_f32, -3.76784_f32, 4.8_f32, 2.95_f32, SoloOasis::Config::BILLBOARD_MODE_FIXED_WALL, 0.6161_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp02.cbt", -2.16967_f32, -4.49305_f32, 2.25572_f32, 0.64_f32, 1.045_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp02.cbt", -2.16967_f32, -4.49305_f32, 1.02028_f32, 0.64_f32, 1.045_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp02.cbt", -2.16967_f32, -4.49305_f32, -0.32686_f32, 0.64_f32, 1.045_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp02.cbt", -2.16967_f32, -4.49305_f32, -1.47853_f32, 0.64_f32, 1.045_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp02.cbt", 1.66697_f32, -4.49305_f32, -5.569_f32, 0.64_f32, 1.045_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp02.cbt", 2.47259_f32, -4.49305_f32, -6.38255_f32, 0.64_f32, 1.045_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp02.cbt", 2.83513_f32, -4.49305_f32, -7.31619_f32, 0.64_f32, 1.045_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp02.cbt", 1.16874_f32, -4.49305_f32, 6.30599_f32, 0.64_f32, 1.045_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp02.cbt", 3.11312_f32, -4.49305_f32, 7.9508_f32, 0.64_f32, 1.045_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    add_sprite("sp02.cbt", 2.3182_f32, -4.49305_f32, 6.75462_f32, 0.64_f32, 1.045_f32, SoloOasis::Config::BILLBOARD_MODE_Y_LOCKED, 0.0_f32, 0.0_f32, 0.0_f32, SoloOasis::Config::MAX_ALPHA_U8_I32)
    @logic = SoloOasis::PressConferenceLogic.new(self, 2.49_f32, 3.87_f32)
    start_music!
    debug_puts "[ROOM] MOUNTED R30 the_press_conference"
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
    debug_puts "[ROOM] UNLOADED R30 the_press_conference"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
