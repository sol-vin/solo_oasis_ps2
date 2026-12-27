# AUTO-GENERATED COV1 ROOM OVERLAY: [R04] pineapple
# Single-room residency: unloaded completely from PS2 RAM & GS VRAM on transition.

require "citrine"
require "../shared/ipc"
require "../shared/room_base"
require "../gameplay/hub_and_beef"

module RoomOverlayHost
  @@base : SoloOasis::RoomBase? = nil
  @@logic : SoloOasis::PineappleLogic? = nil

  def self.init(ipc_addr : UInt32) : Int32
    spawn = Vector3.new(32.48741_f32, -20.24_f32, -0.02618_f32)
    b = SoloOasis::RoomBase.new(
      4,
      "r04_pineapple",
      ipc_addr,
      spawn,
      -1.5708_f32,
      -1,
      true,
      "music.cas",
      true
    )
    b.load_room_font!(true)
    b.add_zone(10, "ov0.cbt", "", "Your soul was lonely and impossible,\nlike a pine tree growing apples", "", "", 0.5_f32, 24, 41, 338, 90, 180, 110, 280, 220, 50, 44, 276, 81, 16, 0, false)
    lg = SoloOasis::PineappleLogic.new(b)
    lg.spawn_apple(4.43638_f32, -20.41526_f32, 0.50058_f32, 100)
    lg.spawn_apple(4.43638_f32, -19.72371_f32, -0.17634_f32, 101)
    lg.spawn_apple(2.81593_f32, -21.47855_f32, -3.48442_f32, 102)
    lg.spawn_apple(-1.5393_f32, -21.47855_f32, -3.48442_f32, 103)
    lg.spawn_apple(-3.23093_f32, -20.70428_f32, 2.54681_f32, 104)
    lg.spawn_apple(2.44191_f32, -21.5343_f32, 2.54681_f32, 105)
    lg.spawn_apple(2.44191_f32, -20.82768_f32, 0.06939_f32, 106)
    lg.spawn_apple(2.70892_f32, -21.59634_f32, -1.39591_f32, 107)
    lg.spawn_apple(-1.72598_f32, -21.59634_f32, -2.22042_f32, 108)
    lg.spawn_apple(-1.72598_f32, -20.87322_f32, 0.54392_f32, 109)
    lg.spawn_apple(-3.00198_f32, -19.76107_f32, -1.5138_f32, 110)
    lg.spawn_apple(-1.69977_f32, -20.02391_f32, -0.29159_f32, 111)
    lg.spawn_apple(-0.55306_f32, -18.57532_f32, -3.08784_f32, 112)
    lg.spawn_apple(2.02837_f32, -19.76146_f32, -2.81704_f32, 113)
    lg.spawn_apple(2.29629_f32, -19.9736_f32, -1.42568_f32, 114)
    lg.spawn_apple(2.29629_f32, -18.5212_f32, 1.37_f32, 115)
    lg.spawn_apple(3.12597_f32, -18.3184_f32, 1.23887_f32, 116)
    lg.spawn_apple(0.42474_f32, -18.3184_f32, 2.13264_f32, 117)
    lg.spawn_apple(-0.14237_f32, -19.57259_f32, 2.62006_f32, 118)
    lg.spawn_apple(-0.56601_f32, -19.84172_f32, 0.72071_f32, 119)
    lg.spawn_apple(-1.28773_f32, -19.30582_f32, 3.49532_f32, 120)
    lg.spawn_apple(-1.28773_f32, -18.20611_f32, 2.49854_f32, 121)
    @@logic = lg
    b.start_music!
    @@base = b
    debug_puts "[ROOM] MOUNTED R04 pineapple"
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
    debug_puts "[ROOM] UNLOADED R04 pineapple"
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
