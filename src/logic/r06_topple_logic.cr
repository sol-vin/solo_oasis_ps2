# R06: `topple` — Twisting 3D Chessboard, 13 Orbit-Spinning Pawns & Line-by-Line Poem

require "citrine"
require "citrine/gl"
require "citrine/audio"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/room_base"

module SoloOasis
  struct FloatingPawn
    property base_pos : Vector3
    property hover_t : Float32
    property seen : Bool

    def initialize(@base_pos : Vector3)
      @hover_t = 0.0_f32
      @seen = false
    end
  end

  class ToppleLogic
    RNG_SEED = 0x70991E55

    SPIN_DURATION_SEC    = 4.00_f32
    EASE_HALF            = 0.50_f32
    EASE_CUBIC_IN_SCALE  = 4.00_f32
    EASE_CUBIC_OUT_SCALE = 2.00_f32
    CLOUD_SPIN_SPEED     = 0.16_f32
    CLOUD_IDLE_SPEED     = 0.03_f32

    GAZE_MAX_DIST        = 1000.0_f32
    GAZE_MIN_PROJ        =    1.0_f32
    GAZE_MAX_PERP_SQ     =    7.8_f32
    PAWN_GAZE_HEIGHT_OFF =   1.75_f32
    CHIME_VOLUME         =   0.85_f32
    HOVER_RISE_RATE      =   0.75_f32
    HOVER_FALL_RATE      =   0.90_f32

    BOARD_CYCLE_SEC     = 8.0000_f32
    BOARD_HOVER_AMP_Y   = 3.8050_f32
    BOARD_POS_KF1_SEC   = 2.8000_f32
    BOARD_POS_KF2_SEC   = 4.0000_f32
    BOARD_POS_SPAN2_SEC = 1.2000_f32
    BOARD_POS_KF3_SEC   = 6.4333_f32
    BOARD_POS_SPAN3_SEC = 2.4333_f32
    BOARD_POS_SPAN4_SEC = 1.5667_f32

    BOARD_YAW_DEG_PER_SEC =     45.0_f32
    BOARD_ROT_KF1_SEC     =     2.03_f32
    BOARD_ROT_KF2_SEC     =     3.30_f32
    BOARD_ROT_SPAN2_SEC   =     1.27_f32
    BOARD_ROT_KF3_SEC     =     4.00_f32
    BOARD_ROT_SPAN3_SEC   =     0.70_f32
    BOARD_ROT_KF4_SEC     =     6.00_f32
    BOARD_ROT_SPAN45_SEC  =     2.00_f32
    BOARD_RX_START_DEG    =     45.0_f32
    BOARD_RX_DIP_DEG      =    -55.1_f32
    BOARD_RX_MID_DEG      =    -18.5_f32
    BOARD_RZ_TILT_DEG     =    -11.5_f32
    BOARD_BASE_Y          = -7.90137_f32
    BOARD_LOCAL_Y_SCALE   =     0.25_f32

    SKY_HEIGHT_OFFSET    =  16.0_f32
    SKY_EXTENT           = 135.0_f32
    SKY_UV_CENTER_OFFSET =   3.0_f32
    SKY_UV_SPAN          =   6.0_f32

    PAWN_OSC_BASE_SPEED  =  0.950_f32
    PAWN_OSC_SPEED_MOD   =          5
    PAWN_OSC_SPEED_STEP  =  0.140_f32
    PAWN_OSC_PHASE_STEP  =  0.700_f32
    PAWN_OSC_AMP_Y       =  0.450_f32
    PAWN_CONTAINER_OFF_Y =  0.661_f32
    PIECE_BASE_OFF_Y     = -0.071_f32
    PAWN_MODEL_OFF_Y     =  0.042_f32
    PAWN_HOVER_LIFT_Y    =  0.910_f32

    POEM_BASE_Y            =      158
    POEM_LINE_STEP_Y       =       28
    POEM_FONT_SIZE         =       18
    POEM_WOBBLE_FREQ       = 1.60_f32
    POEM_WOBBLE_PHASE_STEP = 0.85_f32
    POEM_WOBBLE_AMP_DEG    = 2.50_f32

    @base : RoomBase
    @pawn_mdl : Model
    @piece_mdl : Model
    @board_mdl : Model
    @clouds_tex : Texture
    @chimes : Citrine::Audio::SoundGroup
    @pawns : Array(FloatingPawn)
    @seen_total : Int32
    @revealed_lines : Int32
    @orbit_rad : Float32
    @spin_timer : Float32
    @spin_start_rad : Float32
    @spin_delta_rad : Float32
    @cloud_u : Float32
    @rng : Random

    def initialize(@base : RoomBase)
      @base.auto_hand_icon = false
      @pawn_mdl = Citrine.load_model(@base.asset_path("pawn.cbm"))
      @piece_mdl = Citrine.load_model(@base.asset_path("piece.cbm"))
      @board_mdl = Citrine.load_model(@base.asset_path("board.cbm"))
      @clouds_tex = Texture.load(@base.asset_path("clouds.cbt"))
      @chimes = Citrine::Audio::SoundGroup.load([
        @base.asset_path("look0.vag"),
        @base.asset_path("look1.vag"),
        @base.asset_path("look2.vag"),
      ], Audio::Bus::SFX)
      @pawns = [] of FloatingPawn
      @seen_total = 0
      @revealed_lines = 0
      @orbit_rad = 0.0_f32
      @spin_timer = -1.0_f32
      @spin_start_rad = 0.0_f32
      @spin_delta_rad = 0.0_f32
      @cloud_u = 0.0_f32
      @rng = Random.new(RNG_SEED)
    end

    def add_pawn(uid : Int32, x : Float32, y : Float32, z : Float32) : Nil
      @base.register_interact_prop(uid, "hovering_pawn")
      @pawns << FloatingPawn.new(Vector3.new(x, y, z))
      nil
    end

    private def topple_line(idx : Int32) : String
      case idx
      when 0 then "What does it mean,"
      when 1 then "to stand at the center of everything,"
      when 2 then "to see what it had done for you."
      when 3 then "I think it means you learned to see,"
      else        "you learned to see the topple."
      end
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32

      spinning = (@spin_timer >= 0.0_f32)
      if spinning
        @spin_timer += dt
        u = (@spin_timer / SPIN_DURATION_SEC).clamp(0.0_f32, 1.0_f32)
        eased = u < EASE_HALF ? (EASE_CUBIC_IN_SCALE * u * u * u) : (1.0_f32 - ((-EASE_CUBIC_OUT_SCALE * u + EASE_CUBIC_OUT_SCALE) ** 3) * EASE_HALF)
        @orbit_rad = @spin_start_rad + @spin_delta_rad * eased
        @cloud_u += dt * CLOUD_SPIN_SPEED
        if @spin_timer >= SPIN_DURATION_SEC
          @orbit_rad = @spin_start_rad + @spin_delta_rad
          @spin_timer = -1.0_f32
          spinning = false
        end
      else
        @cloud_u += dt * CLOUD_IDLE_SPEED
      end

      cos_o = Math.cos(@orbit_rad).to_f32
      sin_o = Math.sin(@orbit_rad).to_f32
      eye = @base.fps.eye_position
      ld = @base.fps.look_direction

      if !spinning && !@pawns.empty?
        best_i = -1
        best_t = GAZE_MAX_DIST
        i = 0
        while i < @pawns.size
          pw = @pawns[i]
          ox = pw.base_pos.x * cos_o + pw.base_pos.z * sin_o
          oz = -pw.base_pos.x * sin_o + pw.base_pos.z * cos_o
          cy = pw.base_pos.y + PAWN_GAZE_HEIGHT_OFF + pw.hover_t

          dx = ox - eye.x
          dy = cy - eye.y
          dz = oz - eye.z
          proj = dx * ld.x + dy * ld.y + dz * ld.z
          if proj > GAZE_MIN_PROJ && proj < best_t
            perp_sq = (dx * dx + dy * dy + dz * dz) - proj * proj
            if perp_sq <= GAZE_MAX_PERP_SQ
              best_t = proj
              best_i = i
            end
          end
          i += 1
        end

        if best_i >= 0
          if !@pawns[best_i].seen
            @pawns[best_i].seen = true
            @seen_total += 1
            @chimes.play_next(CHIME_VOLUME)
          elsif @seen_total >= @pawns.size
            @revealed_lines = (@revealed_lines + 1).clamp(0, ToppleItems::POEM_LINE_COUNT)
            @seen_total = 0
            ri = 0
            while ri < @pawns.size
              @pawns[ri].seen = false
              ri += 1
            end
            @spin_start_rad = @orbit_rad
            @spin_delta_rad = Config::HALF_PI + @rng.next_float * Config::HALF_PI
            @spin_timer = 0.0_f32
          end
        end
      end

      i = 0
      while i < @pawns.size
        pw = @pawns[i]
        target_h = pw.seen ? 1.0_f32 : 0.0_f32
        if pw.hover_t < target_h
          pw.hover_t = (pw.hover_t + dt * HOVER_RISE_RATE).clamp(0.0_f32, 1.0_f32)
          @pawns[i] = pw
        elsif pw.hover_t > target_h
          pw.hover_t = (pw.hover_t - dt * HOVER_FALL_RATE).clamp(0.0_f32, 1.0_f32)
          @pawns[i] = pw
        end
        i += 1
      end
      nil
    end

    private def sample_boardhover(t_sec : Float32) : Tuple(Float32, Float32, Float32, Float32)
      cyc = t_sec / BOARD_CYCLE_SEC
      tb = (cyc - cyc.to_i32.to_f32) * BOARD_CYCLE_SEC

      by = if tb < BOARD_POS_KF1_SEC
             u = tb / BOARD_POS_KF1_SEC
             BOARD_HOVER_AMP_Y * (u * u * (3.0_f32 - 2.0_f32 * u))
           elsif tb < BOARD_POS_KF2_SEC
             u = (tb - BOARD_POS_KF1_SEC) / BOARD_POS_SPAN2_SEC
             BOARD_HOVER_AMP_Y * (1.0_f32 - u * u * (3.0_f32 - 2.0_f32 * u))
           elsif tb < BOARD_POS_KF3_SEC
             u = (tb - BOARD_POS_KF2_SEC) / BOARD_POS_SPAN3_SEC
             BOARD_HOVER_AMP_Y * (u * u * (3.0_f32 - 2.0_f32 * u))
           else
             u = (tb - BOARD_POS_KF3_SEC) / BOARD_POS_SPAN4_SEC
             BOARD_HOVER_AMP_Y * (1.0_f32 - u * u * (3.0_f32 - 2.0_f32 * u))
           end

      ry_deg = tb * BOARD_YAW_DEG_PER_SEC
      rx_deg, rz_deg = if tb < BOARD_ROT_KF1_SEC
                         u = tb / BOARD_ROT_KF1_SEC
                         s = u * u * (3.0_f32 - 2.0_f32 * u)
                         {BOARD_RX_START_DEG + (BOARD_RX_DIP_DEG - BOARD_RX_START_DEG) * s, BOARD_RZ_TILT_DEG * (1.0_f32 - s)}
                       elsif tb < BOARD_ROT_KF2_SEC
                         u = (tb - BOARD_ROT_KF1_SEC) / BOARD_ROT_SPAN2_SEC
                         s = u * u * (3.0_f32 - 2.0_f32 * u)
                         {BOARD_RX_DIP_DEG + (BOARD_RX_MID_DEG - BOARD_RX_DIP_DEG) * s, 0.0_f32}
                       elsif tb < BOARD_ROT_KF3_SEC
                         u = (tb - BOARD_ROT_KF2_SEC) / BOARD_ROT_SPAN3_SEC
                         s = u * u * (3.0_f32 - 2.0_f32 * u)
                         {BOARD_RX_MID_DEG * (1.0_f32 - s), 0.0_f32}
                       elsif tb < BOARD_ROT_KF4_SEC
                         u = (tb - BOARD_ROT_KF3_SEC) / BOARD_ROT_SPAN45_SEC
                         s = u * u * (3.0_f32 - 2.0_f32 * u)
                         {BOARD_RX_DIP_DEG * s, 0.0_f32}
                       else
                         u = (tb - BOARD_ROT_KF4_SEC) / BOARD_ROT_SPAN45_SEC
                         s = u * u * (3.0_f32 - 2.0_f32 * u)
                         {BOARD_RX_DIP_DEG + (BOARD_RX_START_DEG - BOARD_RX_DIP_DEG) * s, BOARD_RZ_TILT_DEG * s}
                       end
      {rx_deg, ry_deg, rz_deg, by}
    end

    def draw_3d_extra : Nil
      if @clouds_tex.valid?
        p = @base.fps.position
        u_off = @cloud_u
        sky_y = p.y + SKY_HEIGHT_OFFSET
        GL.push_matrix
        GL.load_identity
        GL.cull_face(GL::CULL_NONE)
        GL.bind_texture(@clouds_tex)
        GL.tex_wrap(false)
        GL.blend_mode(GL::BLEND_ALPHA)
        GL.depth_mask(false)
        GL.begin(GL::TRIANGLE_FAN)
        GL.color(Palette::TOPPLE_CLOUD_MIST)
        GL.tex_coord(u_off + SKY_UV_CENTER_OFFSET, u_off + SKY_UV_CENTER_OFFSET); GL.vertex(p.x, sky_y, p.z)
        GL.color(Palette::TOPPLE_CLOUD_EDGE)
        GL.tex_coord(u_off, u_off); GL.vertex(p.x - SKY_EXTENT, sky_y, p.z - SKY_EXTENT)
        GL.tex_coord(u_off + SKY_UV_SPAN, u_off); GL.vertex(p.x + SKY_EXTENT, sky_y, p.z - SKY_EXTENT)
        GL.tex_coord(u_off + SKY_UV_SPAN, u_off + SKY_UV_SPAN); GL.vertex(p.x + SKY_EXTENT, sky_y, p.z + SKY_EXTENT)
        GL.tex_coord(u_off, u_off + SKY_UV_SPAN); GL.vertex(p.x - SKY_EXTENT, sky_y, p.z + SKY_EXTENT)
        GL.tex_coord(u_off, u_off); GL.vertex(p.x - SKY_EXTENT, sky_y, p.z - SKY_EXTENT)
        GL.end
        GL.depth_mask(true)
        GL.blend_mode(GL::BLEND_NONE)
        GL.unbind_texture
        GL.pop_matrix
      end

      if @board_mdl.handle > 0_u32
        rx_deg, ry_deg, rz_deg, by_local = sample_boardhover(@base.room_time)
        GL.matrix do
          GL.translate(0.0_f32, BOARD_BASE_Y + by_local * BOARD_LOCAL_Y_SCALE, 0.0_f32)
          GL.rotate(ry_deg, 0.0_f32, 1.0_f32, 0.0_f32)
          GL.rotate(rx_deg, 1.0_f32, 0.0_f32, 0.0_f32)
          GL.rotate(rz_deg, 0.0_f32, 0.0_f32, 1.0_f32)
          Citrine.draw_model(@board_mdl, Vector3.zero, 1.0_f32, Palette::WHITE)
        end
      end

      if @pawn_mdl.handle > 0_u32
        cos_o = Math.cos(@orbit_rad).to_f32
        sin_o = Math.sin(@orbit_rad).to_f32
        up_axis = Vector3.up
        unit_scale = Vector3.one
        has_piece = @piece_mdl.handle > 0_u32
        t = @base.room_time
        i = 0
        while i < @pawns.size
          pw = @pawns[i]
          ox = pw.base_pos.x * cos_o + pw.base_pos.z * sin_o
          oz = -pw.base_pos.x * sin_o + pw.base_pos.z * cos_o
          spd = PAWN_OSC_BASE_SPEED + (i % PAWN_OSC_SPEED_MOD).to_f32 * PAWN_OSC_SPEED_STEP
          cont_y = pw.base_pos.y + PAWN_CONTAINER_OFF_Y + Math.sin(t * spd + i.to_f32 * PAWN_OSC_PHASE_STEP).to_f32 * PAWN_OSC_AMP_Y
          eased_h = pw.hover_t * pw.hover_t * (3.0_f32 - 2.0_f32 * pw.hover_t)
          lum = (eased_h * Config::MAX_ALPHA_F32).round.clamp(0.0_f32, Config::MAX_ALPHA_F32).to_u8
          tint = Palette.grayscale(lum)
          face_rad = Math.atan2(-ox, -oz).to_f32

          if has_piece
            Citrine.draw_model_ex(
              @piece_mdl,
              Vector3.new(ox, cont_y + PIECE_BASE_OFF_Y, oz),
              up_axis, face_rad, unit_scale, Palette::WHITE
            )
          end

          Citrine.draw_model_ex(
            @pawn_mdl,
            Vector3.new(ox, cont_y + PAWN_MODEL_OFF_Y + eased_h * PAWN_HOVER_LIFT_Y, oz),
            up_axis, face_rad, unit_scale, tint
          )
          i += 1
        end
      end
      nil
    end

    def draw_2d_extra : Nil
      if @revealed_lines > 0
        fnt = @base.room_font
        t = @base.room_time
        li = 0
        while li < @revealed_lines
          line = topple_line(li)
          cy = POEM_BASE_Y + li * POEM_LINE_STEP_Y
          wobble_deg = Math.sin(t * POEM_WOBBLE_FREQ + li.to_f32 * POEM_WOBBLE_PHASE_STEP).to_f32 * POEM_WOBBLE_AMP_DEG
          fnt.draw_rotated(line, Config::SCREEN_CENTER_X + 1, cy + 1, wobble_deg, POEM_FONT_SIZE, Palette::TOPPLE_POEM_SHADOW_NEAR)
          fnt.draw_rotated(line, Config::SCREEN_CENTER_X - 1, cy, wobble_deg, POEM_FONT_SIZE, Palette::TOPPLE_POEM_SHADOW_FAR)
          fnt.draw_rotated(line, Config::SCREEN_CENTER_X, cy, wobble_deg, POEM_FONT_SIZE, Palette::TOPPLE_POEM_GOLD)
          li += 1
        end
      end
      nil
    end

    def on_exit : Nil
      Citrine.unload_model(@pawn_mdl) if @pawn_mdl.handle > 0_u32
      Citrine.unload_model(@piece_mdl) if @piece_mdl.handle > 0_u32
      Citrine.unload_model(@board_mdl) if @board_mdl.handle > 0_u32
    end
  end
end
