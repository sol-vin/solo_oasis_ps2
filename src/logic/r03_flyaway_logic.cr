# R03: `flyaway` — 64-Bird Autonomous Flock (`FlyawayItems::BirdState`) & First-Person Hands

require "citrine"
require "citrine/billboard3d"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/room_base"

module SoloOasis
  struct Bird
    property x : Float32
    property y : Float32
    property z : Float32
    property tx : Float32
    property tz : Float32
    property timer : Float32
    property anim_t : Float32
    property start_x : Float32
    property start_z : Float32
    property speed_scale : Float32
    property state : FlyawayItems::BirdState
    property flip_h : Bool

    def initialize(
      @x : Float32, @y : Float32, @z : Float32,
      @tx : Float32, @tz : Float32,
      @timer : Float32, @anim_t : Float32,
      @start_x : Float32, @start_z : Float32,
      @speed_scale : Float32,
      @state : FlyawayItems::BirdState,
      @flip_h : Bool,
    )
    end
  end

  class FlyawayLogic
    alias BirdState = FlyawayItems::BirdState

    RNG_SEED            = 0x312DF10C
    DEFAULT_BIRD_SIZE   =    1.0_f32
    FLOOR_BASE_Y        =  -12.5_f32
    HALF_EXTENT_SCALE   =    0.5_f32
    FLOCK_SPAWN_SPAN    =   22.0_f32
    RELEASE_TARGET_SPAN =   21.0_f32
    FLIGHT_BOUNDS_LIMIT =   11.2_f32
    FLEE_BOUNDS_LIMIT   =   11.4_f32

    PECK_TIMER_BASE_SEC   =  5.0_f32
    PECK_TIMER_SPAN_SEC   =  5.0_f32
    IDLE_TIMER_BASE_SEC   =  1.0_f32
    IDLE_TIMER_SPAN_SEC   =  9.0_f32
    POST_FLEE_IDLE_SPAN   =  6.0_f32
    INIT_ANIM_SPAN_SEC    =  4.0_f32
    SPEED_SCALE_BASE      = 0.78_f32
    SPEED_SCALE_SPAN      = 0.32_f32
    INITIAL_GROUND_STATES =        3

    ZONE_ARM_TIME_SEC  =  1.0_f32
    TRUSTED_STILL_SEC  =  5.0_f32
    GRAB_MIN_STILL_SEC = 0.20_f32
    SCARE_STILL_SEC    = 0.25_f32
    FOCUS_MAX_DIST     = 3.25_f32
    FOCUS_MIN_DIST     = 0.15_f32
    FOCUS_MIN_DOT      = 0.78_f32

    RELEASE_FWD_DIST      =  1.1_f32
    RELEASE_HEIGHT_OFFSET = 0.85_f32
    DROP_ANIM_DUR_SEC     = 0.30_f32
    GRAB_ANIM_DUR_SEC     = 0.32_f32
    TAKEOFF_DUR_SEC       = 0.38_f32
    TAKEOFF_LIFT_Y        = 0.45_f32
    MIN_FLIGHT_MANHATTAN  =  5.0_f32
    FLIGHT_SPEED_MPS      =  4.0_f32
    FLIGHT_ARRIVE_EPS     = 0.15_f32
    FLIGHT_ARC_HEIGHT     =  5.0_f32
    GLIDE_START_PROGRESS  = 0.80_f32
    LAND_IDLE_PROB        = 0.34_f32
    LAND_WALK_PROB        = 0.67_f32

    TAKEOFF_PROXIMITY_DIST =  3.0_f32
    FLEE_PROXIMITY_DIST    =  4.0_f32
    FLEE_CALM_DIST         =  5.0_f32
    FLEE_MIN_DIST          = 0.01_f32
    FLEE_SPEED_MPS         =  2.0_f32
    WALK_SPEED_MPS         =  1.0_f32
    WALK_ARRIVE_PAD        = 0.02_f32
    IDLE_TO_WALK_PROB      = 0.25_f32
    PECK_TO_WALK_PROB      = 0.50_f32

    FLIP_MIN_DISP_SQ   = 0.000004_f32
    FLIP_DOT_THRESHOLD =   0.0005_f32

    FRAME_IDLE_BASE    =        0
    FRAME_IDLE_COUNT   =        5
    FRAME_IDLE_FPS     =  7.0_f32
    FRAME_WALK_BASE    =        5
    FRAME_WALK_COUNT   =        5
    FRAME_WALK_FPS     = 10.0_f32
    FRAME_PECK_BASE    =       10
    FRAME_PECK_COUNT   =        2
    FRAME_PECK_FPS     =  4.0_f32
    FRAME_TAKEOFF_BASE =       12
    FRAME_TAKEOFF_MAX  =        3
    FRAME_TAKEOFF_FPS  = 10.5_f32
    FRAME_ASCEND_BASE  =       16
    FRAME_ASCEND_COUNT =        4
    FRAME_ASCEND_FPS   = 12.0_f32
    FRAME_GLIDE_BASE   =       20
    FRAME_GLIDE_MAX    =        7
    FRAME_GLIDE_FPS    = 14.0_f32
    FRAME_GRAB_BASE    =       28
    FRAME_GRAB_MAX     =        3
    FRAME_GRAB_FPS     = 12.5_f32

    DROP_MIN_VIS_SEC      = 0.01_f32
    DROP_FRAME_FPS        = 10.0_f32
    DROP_MAX_FRAME_OFFSET =        2
    HANDS_DRAW_X          =      136
    HANDS_DRAW_Y          =       92
    HANDS_DRAW_W          =      368
    HANDS_DRAW_H          =      356

    @base : RoomBase
    @bird_tex : Texture
    @hands_sheet : SpriteSheet
    @bird_w : Float32
    @bird_h : Float32
    @ground_y : Float32
    @birds : Array(Bird)
    @grabbing_idx : Int32
    @grabbed_idx : Int32
    @focused_bird : Int32
    @drop_anim_t : Float32
    @rng : Random

    def initialize(@base : RoomBase, @bird_w : Float32 = DEFAULT_BIRD_SIZE, @bird_h : Float32 = DEFAULT_BIRD_SIZE)
      @base.auto_hand_icon = false
      @base.footsteps_enabled = false
      @bird_tex = Texture.load(@base.asset_path("bird.cbt"))
      @hands_sheet = SpriteSheet.load(
        @base.asset_path("hands.cbt"),
        FlyawayItems::HANDS_SHEET_COLS,
        FlyawayItems::HANDS_SHEET_ROWS
      )
      @ground_y = FLOOR_BASE_Y + @bird_h * HALF_EXTENT_SCALE
      @birds = Array(Bird).new(FlyawayItems::MAX_BIRDS)
      @grabbing_idx = -1
      @grabbed_idx = -1
      @focused_bird = -1
      @drop_anim_t = 0.0_f32
      @rng = Random.new(RNG_SEED)

      i = 0
      while i < FlyawayItems::MAX_BIRDS
        rx = (@rng.next_float - HALF_EXTENT_SCALE) * FLOCK_SPAWN_SPAN
        rz = (@rng.next_float - HALF_EXTENT_SCALE) * FLOCK_SPAWN_SPAN
        init_mod = i % INITIAL_GROUND_STATES
        init_st = init_mod == 0 ? BirdState::Idle : (init_mod == 1 ? BirdState::Walk : BirdState::Peck)
        init_timer = init_st == BirdState::Peck ? (PECK_TIMER_BASE_SEC + @rng.next_float * PECK_TIMER_SPAN_SEC) : (IDLE_TIMER_BASE_SEC + @rng.next_float * IDLE_TIMER_SPAN_SEC)
        @birds << Bird.new(
          rx, @ground_y, rz,
          (@rng.next_float - HALF_EXTENT_SCALE) * FLOCK_SPAWN_SPAN,
          (@rng.next_float - HALF_EXTENT_SCALE) * FLOCK_SPAWN_SPAN,
          init_timer,
          @rng.next_float * INIT_ANIM_SPAN_SEC,
          rx, rz,
          SPEED_SCALE_BASE + @rng.next_float * SPEED_SCALE_SPAN,
          init_st,
          @rng.next_bool
        )
        i += 1
      end
    end

    private def ground_foraging_state?(st : BirdState) : Bool
      st == BirdState::Idle || st == BirdState::Walk || st == BirdState::Peck
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32
      @drop_anim_t -= dt if @drop_anim_t > 0.0_f32

      fps = @base.fps
      ppos = fps.position
      eye = fps.eye_position
      ldir = fps.look_direction
      fwd = fps.flat_forward
      cam_rx = -fwd.z
      cam_rz = fwd.x

      zones_armed = (@base.room_time >= ZONE_ARM_TIME_SEC)
      trusted = (fps.still_time >= TRUSTED_STILL_SEC)
      can_stand_grab = (!fps.is_moving && fps.still_time >= GRAB_MIN_STILL_SEC)

      @focused_bird = -1
      if @grabbed_idx < 0 && @grabbing_idx < 0 && can_stand_grab
        best_d = FOCUS_MAX_DIST
        i = 0
        while i < @birds.size
          b = @birds[i]
          if ground_foraging_state?(b.state)
            dx = b.x - eye.x
            dy = b.y - eye.y
            dz = b.z - eye.z
            dist = Math.sqrt(dx * dx + dy * dy + dz * dz).to_f32
            if dist > FOCUS_MIN_DIST && dist < best_d
              dot = (dx * ldir.x + dy * ldir.y + dz * ldir.z) / dist
              if dot > FOCUS_MIN_DOT
                best_d = dist
                @focused_bird = i
              end
            end
          end
          i += 1
        end
      end

      if @base.interact_pressed?
        if @grabbed_idx >= 0
          gb = @birds[@grabbed_idx]
          sx = (ppos.x + fwd.x * RELEASE_FWD_DIST).clamp(-FLIGHT_BOUNDS_LIMIT, FLIGHT_BOUNDS_LIMIT)
          sz = (ppos.z + fwd.z * RELEASE_FWD_DIST).clamp(-FLIGHT_BOUNDS_LIMIT, FLIGHT_BOUNDS_LIMIT)
          gb.x = sx
          gb.y = @ground_y + RELEASE_HEIGHT_OFFSET
          gb.z = sz
          gb.start_x = sx
          gb.start_z = sz
          gb.tx = (@rng.next_float - HALF_EXTENT_SCALE) * RELEASE_TARGET_SPAN
          gb.tz = (@rng.next_float - HALF_EXTENT_SCALE) * RELEASE_TARGET_SPAN
          gb.timer = 0.0_f32
          gb.state = BirdState::FlyAscend
          @birds[@grabbed_idx] = gb
          @grabbed_idx = -1
          @drop_anim_t = DROP_ANIM_DUR_SEC
        elsif @grabbing_idx < 0 && @focused_bird >= 0
          @grabbing_idx = @focused_bird
          gb = @birds[@grabbing_idx]
          gb.timer = 0.0_f32
          gb.anim_t = 0.0_f32
          gb.state = BirdState::Grabbing
          @birds[@grabbing_idx] = gb
        end
      end

      i = 0
      while i < @birds.size
        b = @birds[i]
        st = b.state
        b.anim_t = b.anim_t + dt * b.speed_scale
        prev_x = b.x
        prev_z = b.z

        if st == BirdState::Held
          b.x = ppos.x
          b.y = @ground_y
          b.z = ppos.z
        elsif st == BirdState::Grabbing
          b.timer = b.timer + dt
          b.y = @ground_y
          if b.timer >= GRAB_ANIM_DUR_SEC
            b.state = BirdState::Held
            @grabbed_idx = i
            @grabbing_idx = -1
          end
        elsif st == BirdState::Takeoff
          b.timer = b.timer + dt
          b.y = @ground_y + (b.timer / TAKEOFF_DUR_SEC) * TAKEOFF_LIFT_Y
          if b.timer >= TAKEOFF_DUR_SEC
            b.start_x = b.x
            b.start_z = b.z
            tx = (@rng.next_float - HALF_EXTENT_SCALE) * FLOCK_SPAWN_SPAN
            tz = (@rng.next_float - HALF_EXTENT_SCALE) * FLOCK_SPAWN_SPAN
            if (tx - b.x).abs + (tz - b.z).abs < MIN_FLIGHT_MANHATTAN
              tx = -tx
              tz = -tz
            end
            b.tx = tx.clamp(-FLIGHT_BOUNDS_LIMIT, FLIGHT_BOUNDS_LIMIT)
            b.tz = tz.clamp(-FLIGHT_BOUNDS_LIMIT, FLIGHT_BOUNDS_LIMIT)
            b.timer = 0.0_f32
            b.state = BirdState::FlyAscend
          end
        elsif st == BirdState::FlyAscend || st == BirdState::FlyGlide
          tot_dx = b.tx - b.start_x
          tot_dz = b.tz - b.start_z
          tot_d = Math.sqrt(tot_dx * tot_dx + tot_dz * tot_dz).to_f32
          rx = b.tx - b.x
          rz = b.tz - b.z
          rem_d = Math.sqrt(rx * rx + rz * rz).to_f32
          step_d = FLIGHT_SPEED_MPS * dt

          if tot_d < FLIGHT_ARRIVE_EPS || rem_d <= step_d
            b.x = b.tx
            b.y = @ground_y
            b.z = b.tz
            r = @rng.next_float
            if r < LAND_IDLE_PROB
              b.state = BirdState::Idle
              b.timer = IDLE_TIMER_BASE_SEC + @rng.next_float * IDLE_TIMER_SPAN_SEC
            elsif r < LAND_WALK_PROB
              b.state = BirdState::Walk
              b.tx = (@rng.next_float - HALF_EXTENT_SCALE) * FLOCK_SPAWN_SPAN
              b.tz = (@rng.next_float - HALF_EXTENT_SCALE) * FLOCK_SPAWN_SPAN
            else
              b.state = BirdState::Peck
              b.timer = PECK_TIMER_BASE_SEC + @rng.next_float * PECK_TIMER_SPAN_SEC
            end
          else
            nx = b.x + (rx / rem_d) * step_d
            nz = b.z + (rz / rem_d) * step_d
            b.x = nx
            b.z = nz
            cur_dx = nx - b.start_x
            cur_dz = nz - b.start_z
            prog = (Math.sqrt(cur_dx * cur_dx + cur_dz * cur_dz).to_f32 / tot_d).clamp(0.0_f32, 1.0_f32)
            b.y = @ground_y + FLIGHT_ARC_HEIGHT * Math.sin(prog * Config::PI_F32).to_f32
            if st == BirdState::FlyAscend && prog >= GLIDE_START_PROGRESS
              b.state = BirdState::FlyGlide
              b.anim_t = 0.0_f32
            end
          end
        else
          b.y = @ground_y
          dxp = b.x - ppos.x
          dzp = b.z - ppos.z
          dp = Math.sqrt(dxp * dxp + dzp * dzp).to_f32

          if zones_armed && !trusted && st == BirdState::Flee && dp < TAKEOFF_PROXIMITY_DIST
            b.timer = 0.0_f32
            b.anim_t = 0.0_f32
            b.state = BirdState::Takeoff
          elsif zones_armed && !trusted && (fps.is_moving || fps.still_time < SCARE_STILL_SEC) && st != BirdState::Flee && dp < FLEE_PROXIMITY_DIST
            b.state = BirdState::Flee
          end

          st = b.state
          if st == BirdState::Flee
            if dp > FLEE_CALM_DIST || trusted
              b.state = BirdState::Idle
              b.timer = IDLE_TIMER_BASE_SEC + @rng.next_float * POST_FLEE_IDLE_SPAN
            elsif dp > FLEE_MIN_DIST
              b.x = (b.x + (dxp / dp) * FLEE_SPEED_MPS * dt).clamp(-FLEE_BOUNDS_LIMIT, FLEE_BOUNDS_LIMIT)
              b.z = (b.z + (dzp / dp) * FLEE_SPEED_MPS * dt).clamp(-FLEE_BOUNDS_LIMIT, FLEE_BOUNDS_LIMIT)
            end
          elsif st == BirdState::Walk
            wx = b.tx - b.x
            wz = b.tz - b.z
            wd = Math.sqrt(wx * wx + wz * wz).to_f32
            if wd <= WALK_SPEED_MPS * dt + WALK_ARRIVE_PAD
              b.x = b.tx
              b.z = b.tz
              b.state = BirdState::Idle
              b.timer = IDLE_TIMER_BASE_SEC + @rng.next_float * IDLE_TIMER_SPAN_SEC
            else
              b.x = b.x + (wx / wd) * WALK_SPEED_MPS * dt
              b.z = b.z + (wz / wd) * WALK_SPEED_MPS * dt
            end
          elsif st == BirdState::Idle
            b.timer = b.timer - dt
            if b.timer <= 0.0_f32
              if @rng.next_float < IDLE_TO_WALK_PROB
                b.state = BirdState::Walk
                b.tx = (@rng.next_float - HALF_EXTENT_SCALE) * FLOCK_SPAWN_SPAN
                b.tz = (@rng.next_float - HALF_EXTENT_SCALE) * FLOCK_SPAWN_SPAN
              else
                b.state = BirdState::Peck
                b.timer = PECK_TIMER_BASE_SEC + @rng.next_float * PECK_TIMER_SPAN_SEC
              end
            end
          elsif st == BirdState::Peck
            b.timer = b.timer - dt
            if b.timer <= 0.0_f32
              if @rng.next_float < PECK_TO_WALK_PROB
                b.state = BirdState::Walk
                b.tx = (@rng.next_float - HALF_EXTENT_SCALE) * FLOCK_SPAWN_SPAN
                b.tz = (@rng.next_float - HALF_EXTENT_SCALE) * FLOCK_SPAWN_SPAN
              else
                b.state = BirdState::Idle
                b.timer = IDLE_TIMER_BASE_SEC + @rng.next_float * IDLE_TIMER_SPAN_SEC
              end
            end
          end
        end

        disp_x = b.x - prev_x
        disp_z = b.z - prev_z
        if disp_x * disp_x + disp_z * disp_z > FLIP_MIN_DISP_SQ
          dot_r = disp_x * cam_rx + disp_z * cam_rz
          if dot_r > FLIP_DOT_THRESHOLD
            b.flip_h = false
          elsif dot_r < -FLIP_DOT_THRESHOLD
            b.flip_h = true
          end
        end

        @birds[i] = b
        i += 1
      end
      nil
    end

    private def bird_sheet_frame(state : BirdState, anim_t : Float32) : Int32
      case state
      when BirdState::Idle
        FRAME_IDLE_BASE + ((anim_t * FRAME_IDLE_FPS).to_i32 % FRAME_IDLE_COUNT)
      when BirdState::Walk, BirdState::Flee
        FRAME_WALK_BASE + ((anim_t * FRAME_WALK_FPS).to_i32 % FRAME_WALK_COUNT)
      when BirdState::Peck
        FRAME_PECK_BASE + ((anim_t * FRAME_PECK_FPS).to_i32 % FRAME_PECK_COUNT)
      when BirdState::Takeoff
        FRAME_TAKEOFF_BASE + (anim_t * FRAME_TAKEOFF_FPS).to_i32.clamp(0, FRAME_TAKEOFF_MAX)
      when BirdState::FlyAscend
        FRAME_ASCEND_BASE + ((anim_t * FRAME_ASCEND_FPS).to_i32 % FRAME_ASCEND_COUNT)
      when BirdState::FlyGlide
        FRAME_GLIDE_BASE + (anim_t * FRAME_GLIDE_FPS).to_i32.clamp(0, FRAME_GLIDE_MAX)
      else
        FRAME_GRAB_BASE + (anim_t * FRAME_GRAB_FPS).to_i32.clamp(0, FRAME_GRAB_MAX)
      end
    end

    def draw_3d_extra : Nil
      return unless @bird_tex.valid?
      cam = @base.fps.camera
      i = 0
      while i < @birds.size
        b = @birds[i]
        if b.state != BirdState::Held
          fr = bird_sheet_frame(b.state, b.anim_t)
          Citrine::Billboard3D.draw_frame(
            cam, @bird_tex,
            Vector3.new(b.x, b.y, b.z),
            @bird_w, @bird_h,
            FlyawayItems::BIRD_SHEET_COLS, FlyawayItems::BIRD_SHEET_ROWS, fr,
            mode: Citrine::Billboard3D::BillboardMode::YLocked,
            tint: Palette::WHITE,
            flip_h: b.flip_h,
            alpha_cutout: true
          )
        end
        i += 1
      end
      nil
    end

    def draw_2d_extra : Nil
      return unless @hands_sheet.valid?
      hframe = if @drop_anim_t > DROP_MIN_VIS_SEC
                 FlyawayItems::HAND_FRAME_DROP_0 + (((DROP_ANIM_DUR_SEC - @drop_anim_t) * DROP_FRAME_FPS).to_i32.clamp(0, DROP_MAX_FRAME_OFFSET))
               elsif @grabbed_idx >= 0
                 FlyawayItems::HAND_FRAME_HOLDING
               elsif @grabbing_idx >= 0
                 FlyawayItems::HAND_FRAME_REACHING
               elsif @focused_bird >= 0
                 FlyawayItems::HAND_FRAME_READY
               else
                 FlyawayItems::HAND_FRAME_IDLE
               end
      @hands_sheet.draw(hframe, HANDS_DRAW_X, HANDS_DRAW_Y, width: HANDS_DRAW_W, height: HANDS_DRAW_H)
      nil
    end

    def on_exit : Nil
    end
  end
end
