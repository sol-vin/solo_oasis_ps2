# AUTO-GENERATED COV1 ROOM OVERLAY: [R06] topple
# Single-room residency: unloaded completely from PS2 RAM, GS VRAM, & SPU2 RAM on transition.

require "citrine"
require "citrine/overlay"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/ipc"
require "../shared/room_base"
require "../logic/r06_topple_logic"

class RoomScene < SoloOasis::RoomBase
  @logic : SoloOasis::ToppleLogic?

  def initialize(state : SoloOasis::GameState)
    super(
      state,
      SoloOasis::Rooms::TOPPLE,
      "r06_topple",
      Vector3.new(10.91151_f32, -6.295_f32, 0.0_f32),
      -1.5708_f32,
      SoloOasis::Rooms::NONE,
      true,
      "music.cas",
      true
    )
    @logic = nil
  end

  def enter
    load_room_font!(true)
    lg = SoloOasis::ToppleLogic.new(self)
    lg.add_pawn(SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST, 9.13944_f32, -2.62169_f32, 41.01892_f32)
    lg.add_pawn(SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST + 1, 32.3547_f32, -0.52671_f32, 28.36452_f32)
    lg.add_pawn(SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST + 2, 30.36086_f32, -0.52671_f32, 6.99135_f32)
    lg.add_pawn(SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST + 3, 37.93494_f32, -0.52671_f32, -8.27686_f32)
    lg.add_pawn(SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST + 4, 30.36086_f32, 1.95058_f32, -23.78812_f32)
    lg.add_pawn(SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST + 5, 10.19856_f32, 1.95058_f32, -32.88554_f32)
    lg.add_pawn(SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST + 6, -3.85516_f32, 1.95058_f32, -26.5748_f32)
    lg.add_pawn(SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST + 7, -13.11522_f32, 0.18548_f32, -31.18486_f32)
    lg.add_pawn(SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST + 8, -32.65375_f32, -2.94195_f32, -37.26784_f32)
    lg.add_pawn(SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST + 9, -1.01299_f32, -0.12166_f32, 35.95628_f32)
    lg.add_pawn(SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST + 10, -25.1631_f32, -0.12166_f32, 34.90646_f32)
    lg.add_pawn(SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST + 11, -32.76222_f32, 7.95394_f32, 19.08839_f32)
    lg.add_pawn(SoloOasis::ToppleItems::PROP_HOVERING_PAWN_FIRST + 12, -31.47925_f32, -0.85572_f32, -10.50787_f32)
    @logic = lg
    start_music!
    debug_puts "[ROOM] MOUNTED R06 topple"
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
    debug_puts "[ROOM] UNLOADED R06 topple"
    nil
  end
end

Citrine.export_overlay(RoomScene, SoloOasis::GameState)
