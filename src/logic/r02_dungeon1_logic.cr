# R02: `dungeon1` — 29 Blinking Single-Frame Dark Eyes & 72 Cursed Un-pickable Weapons

require "citrine"
require "citrine/audio"
require "citrine/billboard3d"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/room_base"

module SoloOasis
  struct BlinkingEye
    property pos : Vector3
    property w : Float32
    property h : Float32
    property yaw : Float32

    def initialize(@pos : Vector3, @w : Float32, @h : Float32, @yaw : Float32)
    end
  end

  struct DisappearingLog
    property msg_idx : Int32
    property timer : Float32

    def initialize(@msg_idx : Int32, @timer : Float32)
    end
  end

  class Dungeon1Logic
    WEAPON_INTERACT_RADIUS =   0.25_f32
    RNG_SEED               = 0x116E0123

    EYE_OPEN_MAX_STEP   =       5
    EYE_CLOSED_MAX_STEP =      24
    EYE_REOPEN_MIRROR   =      30
    EYE_BASE_FPS        = 3.5_f32
    EYE_FPS_HASH_MULT   =      37
    EYE_FPS_HASH_MOD    =      71
    EYE_FPS_STEP_SCALE  = 0.1_f32
    EYE_PHASE_MULT      =      11

    LOG_DURATION_SEC = 4.0_f32
    LOG_FADE_OUT_SEC = 1.0_f32
    LOG_ORIGIN_X     =      10
    LOG_ORIGIN_Y     =      10
    LOG_LINE_STEP_Y  =      20
    LOG_FONT_SIZE    =      16

    @base : RoomBase
    @eyes_tex : Texture
    @eyes : Array(BlinkingEye)
    @cups : Citrine::Audio::SoundGroup
    @logs : Array(DisappearingLog)
    @rng : Random
    @interacted_this_frame : Bool

    def initialize(@base : RoomBase)
      @base.fps.interact_radius = WEAPON_INTERACT_RADIUS
      @eyes_tex = Texture.load(@base.asset_path("eyes.cbt"))
      @eyes = [] of BlinkingEye
      @cups = Citrine::Audio::SoundGroup.new(Audio::Bus::SFX)
      Dungeon1Items::CUP_SFX_COUNT.times { |i| @cups.add(@base.asset_path("cup#{i}.vag")) }
      @logs = [] of DisappearingLog
      @rng = Random.new(RNG_SEED)
      @interacted_this_frame = false

      @base.fps.on_primary_interact do |_ctrl, hit|
        if @base.registry.interactable?(hit.user_id)
          trigger_weapon_rejection!
          @interacted_this_frame = true
        end
      end
    end

    def register_weapon(uid : Int32) : Nil
      @base.register_interact_prop(uid, "cursed_weapon")
      nil
    end

    def add_eye(x : Float32, y : Float32, z : Float32, w : Float32, h : Float32, yaw : Float32) : Nil
      @eyes << BlinkingEye.new(Vector3.new(x, y, z), w, h, yaw)
      nil
    end

    private def trigger_weapon_rejection! : Nil
      @cups.play_random
      push_log_line!(@rng.rand(Dungeon1Items::FAILURE_MESSAGE_COUNT))
      nil
    end

    private def failure_message(idx : Int32) : String
      case idx % Dungeon1Items::FAILURE_MESSAGE_COUNT
      when 0 then "It's stuck"
      when 1 then "Too slippery?"
      when 2 then "I don't feel like picking that up right now"
      when 3 then "Too heavy..."
      when 4 then "It's too hard to grab"
      when 5 then "There must be a better one somewhere..."
      when 6 then "You try to grab it.... FAILURE."
      when 7 then "Your hands are too clumsy to wield this"
      when 8 then "You do not have a high enough level to equip this"
      when 9 then "Not feeling it."
      else        "Your hands went straight through"
      end
    end

    private def eye_frame_for_step(step : Int32) : Int32
      s = step % Dungeon1Items::EYE_CYCLE_STEPS
      if s <= EYE_OPEN_MAX_STEP
        s
      elsif s <= EYE_CLOSED_MAX_STEP
        Dungeon1Items::EYE_CLOSED_FRAME
      else
        EYE_REOPEN_MIRROR - s
      end
    end

    private def push_log_line!(msg_i : Int32) : Nil
      if @logs.size >= Dungeon1Items::MAX_LOG_LINES
        @logs.delete_at(0)
      end
      @logs << DisappearingLog.new(msg_i, LOG_DURATION_SEC)
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      i = 0
      while i < @logs.size
        rem = @logs[i].timer - dt
        if rem > 0.0_f32
          @logs[i].timer = rem
          i += 1
        else
          @logs.delete_at(i)
        end
      end

      if !@interacted_this_frame && @base.registry.interactable?(@base.fps.focused_user_id) && @base.interact_pressed?
        trigger_weapon_rejection!
      end
      @interacted_this_frame = false
      nil
    end

    def draw_3d_extra : Nil
      return unless @eyes_tex.valid?
      cam = @base.fps.camera
      t = @base.room_time
      i = 0
      while i < @eyes.size
        fps_e = EYE_BASE_FPS + ((i * EYE_FPS_HASH_MULT) % EYE_FPS_HASH_MOD).to_f32 * EYE_FPS_STEP_SCALE
        step_i = (t * fps_e + (i * EYE_PHASE_MULT).to_f32).to_i32
        fr = eye_frame_for_step(step_i)
        if fr < Dungeon1Items::EYE_CLOSED_FRAME
          e = @eyes[i]
          ylocked = e.yaw > Dungeon1Items::YLOCKED_YAW_SENTINEL
          bmode = ylocked ? Citrine::Billboard3D::BillboardMode::YLocked : Citrine::Billboard3D::BillboardMode::FixedWall
          Citrine::Billboard3D.draw_frame(
            cam, @eyes_tex, e.pos, e.w, e.h,
            Dungeon1Items::EYE_SHEET_COLS, Dungeon1Items::EYE_SHEET_ROWS, fr,
            mode: bmode,
            wall_yaw: ylocked ? 0.0_f32 : e.yaw,
            alpha_cutout: true,
            nearest_filter: true
          )
        end
        i += 1
      end
      nil
    end

    def draw_2d_extra : Nil
      return if @logs.empty?
      fnt = @base.room_font
      row = 0
      while row < @logs.size
        lg = @logs[row]
        a = (lg.timer < LOG_FADE_OUT_SEC ? (lg.timer * Config::MAX_ALPHA_F32) : Config::MAX_ALPHA_F32).clamp(0.0_f32, Config::MAX_ALPHA_F32).to_u8
        msg = failure_message(lg.msg_idx)
        yy = LOG_ORIGIN_Y + row * LOG_LINE_STEP_Y
        out_c = Palette.with_alpha(Palette::DUNGEON1_LOG_OUTLINE, a)
        fg_c = Palette.with_alpha(Palette::DUNGEON1_LOG_GOLD, a)
        fnt.draw_aligned(msg, LOG_ORIGIN_X - 1, yy, LOG_FONT_SIZE, out_c, align: TextAlign::Left)
        fnt.draw_aligned(msg, LOG_ORIGIN_X + 1, yy, LOG_FONT_SIZE, out_c, align: TextAlign::Left)
        fnt.draw_aligned(msg, LOG_ORIGIN_X, yy - 1, LOG_FONT_SIZE, out_c, align: TextAlign::Left)
        fnt.draw_aligned(msg, LOG_ORIGIN_X, yy + 1, LOG_FONT_SIZE, out_c, align: TextAlign::Left)
        fnt.draw_aligned(msg, LOG_ORIGIN_X, yy, LOG_FONT_SIZE, fg_c, align: TextAlign::Left)
        row += 1
      end
      nil
    end

    def on_exit : Nil
    end
  end
end
