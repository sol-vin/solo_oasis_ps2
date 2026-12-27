# AUTO-GENERATED COV1 ROOM OVERLAY: [R29] thebuns
# Single-room residency: unloaded completely from PS2 RAM & GS VRAM on transition.

require "citrine"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/veggie_and_finale"

module RoomOverlayHost
  @@base : SoloOasis::RoomBase? = nil
  @@logic : SoloOasis::TheBunsLogic? = nil

  def self.init(ipc_addr : UInt32) : Int32
    spawn = Vector3.new(8.125_f32, -9.5_f32, 0.0_f32)
    b = SoloOasis::RoomBase.new(
      29,
      "r29_thebuns",
      ipc_addr,
      spawn,
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    b.add_sprite("sp00.cbt", 0.04345_f32, -11.75056_f32, 0.04041_f32, 2.952_f32, 1.818_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_sprite("sp01.cbt", 0.07093_f32, -11.43361_f32, -2.36089_f32, 1.52_f32, 2.312_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    lg = SoloOasis::TheBunsLogic.new(b, 2.04_f32, 2.21_f32)
    @@logic = lg
    b.start_music!
    @@base = b
    debug_puts "[ROOM] MOUNTED R29 thebuns"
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
    debug_puts "[ROOM] UNLOADED R29 thebuns"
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
