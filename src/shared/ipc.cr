# Shared Persistent Host <-> COV1 Overlay IPC Mailbox Layout & Progression Rules
# Resides in a fixed 64-word `Pointer(Int32)` buffer in Host RAM whose physical address
# is passed to `__ovl_init(ipc_addr : UInt32)` on every room mount.

module SoloOasisIPC
  IPC_WORDS = 64

  # Persistent Soup Track Progress Flags
  IPC_HAS_BEEF    = 0
  IPC_HAS_CHICKEN = 1
  IPC_HAS_VEGGIE  = 2

  # Active Room & Transition Request
  IPC_CUR_ROOM  = 3
  IPC_NEXT_ROOM = 4 # -1 = stay, 0..31 = transition via Loading Screen to target room

  # Live Per-Frame HUD & Settings Channels
  IPC_HAND_ALPHA     =  5 # 0..255 center interact HandIcon alpha
  IPC_SENS_MILLI     =  6 # DualShock right-stick rad/sec * 1000 (default 2650)
  IPC_VOL_PCT        =  7 # Master audio volume 0..100 (default 85)
  IPC_HIDE_TITLECARD =  8 # 1 while dialpad/death UI wants TitleCard suppressed
  IPC_PLAYER_X_MM    =  9 # Live player X in millimeters (telemetry)
  IPC_PLAYER_Y_MM    = 10 # Live player Y in millimeters (telemetry)
  IPC_PLAYER_Z_MM    = 11 # Live player Z in millimeters (telemetry)
  IPC_ROOM_FRAMES    = 12 # Frames elapsed in active room
  IPC_AUTO_TOUR      = 13 # 1 when automated PCSX2 soak test drives 32-room tour
  IPC_PLAY_FOOTSTEP  = 14 # 1 set by room to fire resident global footstep on Host
  IPC_PAUSED         = 15 # 1 while Host PauseMenu is active
  IPC_DT_MICRO       = 16 # Clamped frame dt in microseconds (Host -> Overlay)
  IPC_STREAM_MS      = 17 # Active room SPU2 stream elapsed time in milliseconds
  IPC_TRANSITIONS    = 18 # Total completed room-to-room transitions

  TRACK_HUB      = 0
  TRACK_BEEF     = 1
  TRACK_CHICKEN  = 2
  TRACK_VEGGIE   = 3
  TRACK_MUSHROOM = 4

  # Exact sequential room progression matching all 32 `soupjam_2026` `.tscn` `next_room` links:
  # - Beef (1..9) -> 0
  # - Chicken (10..22) -> 0
  # - Veggie (23..29) -> 0
  # - Mushroom Finale (30 -> 31 -> 0)
  def self.next_room_for(room_id : Int32) : Int32
    if room_id >= 1 && room_id <= 8
      room_id + 1
    elsif room_id == 9
      0
    elsif room_id >= 10 && room_id <= 21
      room_id + 1
    elsif room_id == 22
      0
    elsif room_id >= 23 && room_id <= 28
      room_id + 1
    elsif room_id == 29
      0
    elsif room_id == 30
      31
    else
      0
    end
  end
end
