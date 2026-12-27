# AUTO-GENERATED COV1 ROOM OVERLAY: [R06] topple
# Single-room residency: unloaded completely from PS2 RAM & GS VRAM on transition.

require "citrine"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/hub_and_beef"

module RoomOverlayHost
  @@base : SoloOasis::RoomBase? = nil
  @@logic : SoloOasis::ToppleLogic? = nil

  def self.init(ipc_addr : UInt32) : Int32
    spawn = Vector3.new(10.91151_f32, -6.295_f32, 0.0_f32)
    b = SoloOasis::RoomBase.new(
      6,
      "r06_topple",
      ipc_addr,
      spawn,
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    b.load_room_font!(true)
    lg = SoloOasis::ToppleLogic.new(b)
    lg.add_pawn(9.13944_f32, -2.62169_f32, 41.01892_f32)
    lg.add_pawn(32.3547_f32, -0.52671_f32, 28.36452_f32)
    lg.add_pawn(30.36086_f32, -0.52671_f32, 6.99135_f32)
    lg.add_pawn(37.93494_f32, -0.52671_f32, -8.27686_f32)
    lg.add_pawn(30.36086_f32, 1.95058_f32, -23.78812_f32)
    lg.add_pawn(10.19856_f32, 1.95058_f32, -32.88554_f32)
    lg.add_pawn(-3.85516_f32, 1.95058_f32, -26.5748_f32)
    lg.add_pawn(-13.11522_f32, 0.18548_f32, -31.18486_f32)
    lg.add_pawn(-32.65375_f32, -2.94195_f32, -37.26784_f32)
    lg.add_pawn(-1.01299_f32, -0.12166_f32, 35.95628_f32)
    lg.add_pawn(-25.1631_f32, -0.12166_f32, 34.90646_f32)
    lg.add_pawn(-32.76222_f32, 7.95394_f32, 19.08839_f32)
    lg.add_pawn(-31.47925_f32, -0.85572_f32, -10.50787_f32)
    @@logic = lg
    b.start_music!
    @@base = b
    debug_puts "[ROOM] MOUNTED R06 topple"
    1
  end

  def self.step : Int32
    if b = @@base
      dt = b.step_common
      if lg = @@logic
        lg.step(dt)
      end
    end
    1
  end

  def self.draw : Int32
    if b = @@base
      Citrine.clear_background(b.clear_color)
      Citrine.begin_mode_3d(b.fps.camera)
      b.draw_3d_world_and_sprites
      if lg = @@logic
        lg.draw_3d_extra
      end
      Citrine.end_mode_3d
      if lg = @@logic
        lg.draw_2d_extra
      end
      b.draw_2d_overlays_and_hud(false)
    end
    1
  end

  def self.shutdown : Int32
    if lg = @@logic
      lg.free!
    end
    @@logic = nil
    if b = @@base
      b.shutdown!
    end
    @@base = nil
    debug_puts "[ROOM] UNLOADED R06 topple"
    1
  end
end

def __ovl_init(ipc_addr : UInt32) : Int32
  RoomOverlayHost.init(ipc_addr)
end

def __ovl_step : Int32
  RoomOverlayHost.step
end

def __ovl_draw : Int32
  RoomOverlayHost.draw
end

def __ovl_shutdown : Int32
  RoomOverlayHost.shutdown
end
