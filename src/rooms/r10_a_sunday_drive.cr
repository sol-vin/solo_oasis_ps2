# AUTO-GENERATED COV1 ROOM OVERLAY: [R10] a_sunday_drive
# Single-room residency: unloaded completely from PS2 RAM & GS VRAM on transition.

require "citrine"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/chicken_track"

module RoomOverlayHost
  @@base : SoloOasis::RoomBase? = nil
  @@logic : SoloOasis::SundayDriveLogic? = nil

  def self.init(ipc_addr : UInt32) : Int32
    spawn = Vector3.new(13.0_f32, -1.13_f32, 0.0_f32)
    b = SoloOasis::RoomBase.new(
      10,
      "r10_a_sunday_drive",
      ipc_addr,
      spawn,
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    b.add_footstep("fs0.vag")
    b.add_footstep("fs1.vag")
    b.add_footstep("fs2.vag")
    b.add_sprite("sp00.cbt", 0.0_f32, -2.43792_f32, 0.0_f32, 1.166_f32, 6.6_f32, 2, 0.0_f32, 0.0_f32, 0.0_f32, 255)
    b.add_zone(10, "ov0.cbt", "", "", "zs0.vag", "", 0.5_f32, 206, 181, 228, 143, 180, 110, 280, 220, 120, 180, 400, 100, 16, 1, false)
    lg = SoloOasis::SundayDriveLogic.new(b)
    @@logic = lg
    b.start_music!
    @@base = b
    debug_puts "[ROOM] MOUNTED R10 a_sunday_drive"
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
    debug_puts "[ROOM] UNLOADED R10 a_sunday_drive"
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
