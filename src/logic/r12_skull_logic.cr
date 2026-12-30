# R12: `skull` — 4-State Lip-Synced Quest Machine (`SkullItems::QuestState`) & Hidden Vape

require "citrine"
require "citrine/audio"
require "citrine/billboard3d"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/room_base"
require "../shared/sequence_player"

module SoloOasis
  class SkullLogic
    alias QuestState = SkullItems::QuestState

    MOUTH_LERP_RATE     = 30.00_f32
    QUEST_ARM_DELAY_SEC =  1.00_f32
    MIN_SEQ_DUR_SEC     =  1.00_f32
    SEQ_END_MARGIN_SEC  =  0.15_f32

    VAPE_BOB_FREQ_RAD = 3.200_f32
    VAPE_BOB_AMP_Y    = 0.060_f32
    VAPE_BILLBOARD_W  = 0.960_f32
    VAPE_BILLBOARD_H  = 0.934_f32

    SKULL_CENTER_Y      = -22.737467_f32
    SKULL_LAYER_W       =       2.00_f32
    SKULL_LAYER_H       =       3.50_f32
    MIN_GAZE_XZ_DIST    =       0.05_f32
    LAYER_PARALLAX_STEP =      0.018_f32
    LAYER_IDX_MOUTH     =        2.0_f32
    LAYER_IDX_BRAIN     =        3.0_f32
    LAYER_IDX_FACE      =        4.0_f32
    BRAIN_ANIM_FPS      =        5.0_f32

    QUEST_BANNER_X         = 198
    QUEST_BANNER_Y         = 412
    QUEST_BANNER_FONT_SIZE =  14

    @base : RoomBase
    @sk_bg : Texture
    @sk_face : Texture
    @sk_reg : Texture
    @sk_trg : Texture
    @sk_hap : Texture
    @sk_mth : Texture
    @brain_tex : Texture
    @vape_tex : Texture

    @seq : SequencePlayer
    @mouth_track : Int32
    @state : QuestState
    @initialized_state : Bool
    @has_vape : Bool
    @vape_pos : Vector3
    @mouth_y : Float32

    def initialize(@base : RoomBase, @vape_pos : Vector3)
      @base.register_zone_item(SkullItems::TRIGGER_SKULL_ALTAR, "skull_altar_zone")
      @base.register_collectible(SkullItems::PROP_HIDDEN_VAPE, "hidden_vape", 1)

      @sk_bg = Texture.load(@base.asset_path("sk_bg.cbt"))
      @sk_face = Texture.load(@base.asset_path("sk_face.cbt"))
      @sk_reg = Texture.load(@base.asset_path("sk_reg.cbt"))
      @sk_trg = Texture.load(@base.asset_path("sk_trg.cbt"))
      @sk_hap = Texture.load(@base.asset_path("sk_hap.cbt"))
      @sk_mth = Texture.load(@base.asset_path("sk_mth.cbt"))
      @brain_tex = Texture.load(@base.asset_path("brain.cbt"))
      @vape_tex = Texture.load(@base.asset_path("vape.cbt"))

      @seq = SequencePlayer.new
      @mouth_track = -1
      @state = QuestState::Attention
      @initialized_state = false
      @has_vape = false
      @mouth_y = 0.0_f32

      @base.fps.on_primary_interact do |_ctrl, hit|
        if hit.user_id == SkullItems::PROP_HIDDEN_VAPE
          collect_vape!(hit.collider_index)
        end
      end

      enter_state!(QuestState::Attention)
    end

    private def collect_vape!(collider_idx : Int32) : Nil
      return if @has_vape
      if @base.registry.mark_collected!(SkullItems::PROP_HIDDEN_VAPE) > 0
        @has_vape = true
        @base.world.set_collider_enabled(collider_idx, false) if collider_idx >= 0
      end
      nil
    end

    private def enter_state!(new_state : QuestState) : Nil
      return if @initialized_state && @state == new_state
      @initialized_state = true
      @state = new_state
      cas_fn = case new_state
               when QuestState::Attention  then "att.cas"
               when QuestState::GiveQuest  then "give.cas"
               when QuestState::CheckQuest then "chk.cas"
               else                             "done.cas"
               end
      cseq_fn = case new_state
                when QuestState::Attention  then "att.cseq"
                when QuestState::GiveQuest  then "give.cseq"
                when QuestState::CheckQuest then "chk.cseq"
                else                             "done.cseq"
                end
      loop_flag = (new_state != QuestState::GiveQuest)
      Audio.stop_music
      @seq.load_from_file(@base.asset_path(cseq_fn))
      @mouth_track = @seq.find_track("mouth:y")
      Audio.play_music(@base.asset_path(cas_fn), loop: loop_flag)
      nil
    end

    def step(dt : Float32) : Nil
      return if dt <= 0.0_f32

      t_stream = Audio.stream_elapsed_seconds
      target_my = (@seq.loaded && @mouth_track >= 0) ? @seq.sample_float(@mouth_track, t_stream, 0.0_f32) : 0.0_f32
      lerp_k = (MOUTH_LERP_RATE * dt).clamp(0.0_f32, 1.0_f32)
      @mouth_y += (target_my - @mouth_y) * lerp_k

      if !@has_vape && @base.fps.focused_user_id == SkullItems::PROP_HIDDEN_VAPE && @base.interact_pressed?
        collect_vape!(@base.fps.focused_collider_index)
      end

      if @base.room_time >= QUEST_ARM_DELAY_SEC
        in_quest_zone = @base.fps.trigger_active?(SkullItems::TRIGGER_SKULL_ALTAR)
        if @state == QuestState::Attention && in_quest_zone
          enter_state!(QuestState::GiveQuest)
        elsif @state == QuestState::GiveQuest
          if @has_vape && in_quest_zone
            enter_state!(QuestState::Completed)
          elsif @seq.duration > MIN_SEQ_DUR_SEC && t_stream >= (@seq.duration - SEQ_END_MARGIN_SEC)
            enter_state!(QuestState::CheckQuest)
          end
        elsif @state == QuestState::CheckQuest && @has_vape && in_quest_zone
          enter_state!(QuestState::Completed)
        end
      end
      nil
    end

    def draw_3d_extra : Nil
      cam = @base.fps.camera

      if !@has_vape && @vape_tex.valid?
        bob = Math.sin(@base.room_time * VAPE_BOB_FREQ_RAD).to_f32 * VAPE_BOB_AMP_Y
        Citrine::Billboard3D.draw(
          cam, @vape_tex,
          Vector3.new(@vape_pos.x, @vape_pos.y + bob, @vape_pos.z),
          VAPE_BILLBOARD_W, VAPE_BILLBOARD_H,
          mode: Citrine::Billboard3D::BillboardMode::YLocked,
          alpha_cutout: true,
          nearest_filter: true
        )
      end

      ppos = @base.fps.position
      dx = ppos.x
      dz = ppos.z
      d_xz = Math.sqrt(dx * dx + dz * dz).to_f32
      nx = d_xz > MIN_GAZE_XZ_DIST ? (dx / d_xz) : 1.0_f32
      nz = d_xz > MIN_GAZE_XZ_DIST ? (dz / d_xz) : 0.0_f32

      if @sk_bg.valid?
        Citrine::Billboard3D.draw(
          cam, @sk_bg, Vector3.new(0.0_f32, SKULL_CENTER_Y, 0.0_f32), SKULL_LAYER_W, SKULL_LAYER_H,
          mode: Citrine::Billboard3D::BillboardMode::YLocked, alpha_cutout: true, nearest_filter: true
        )
      end

      eyes_tex = if @state == QuestState::Completed
                   @sk_hap
                 elsif @state == QuestState::GiveQuest || @state == QuestState::CheckQuest
                   @sk_trg
                 else
                   @sk_reg
                 end
      if eyes_tex.valid?
        Citrine::Billboard3D.draw(
          cam, eyes_tex, Vector3.new(nx * LAYER_PARALLAX_STEP, SKULL_CENTER_Y, nz * LAYER_PARALLAX_STEP), SKULL_LAYER_W, SKULL_LAYER_H,
          mode: Citrine::Billboard3D::BillboardMode::YLocked, alpha_cutout: true, nearest_filter: true
        )
      end

      if @sk_mth.valid?
        m_off = LAYER_PARALLAX_STEP * LAYER_IDX_MOUTH
        Citrine::Billboard3D.draw(
          cam, @sk_mth, Vector3.new(nx * m_off, SKULL_CENTER_Y + @mouth_y, nz * m_off), SKULL_LAYER_W, SKULL_LAYER_H,
          mode: Citrine::Billboard3D::BillboardMode::YLocked, alpha_cutout: true, nearest_filter: true
        )
      end

      if @brain_tex.valid?
        b_off = LAYER_PARALLAX_STEP * LAYER_IDX_BRAIN
        bf = (@base.room_time * BRAIN_ANIM_FPS).to_i32 % SkullItems::BRAIN_FRAME_COUNT
        Citrine::Billboard3D.draw_frame(
          cam, @brain_tex, Vector3.new(nx * b_off, SKULL_CENTER_Y, nz * b_off), SKULL_LAYER_W, SKULL_LAYER_H,
          SkullItems::BRAIN_SHEET_COLS, SkullItems::BRAIN_SHEET_ROWS, bf,
          mode: Citrine::Billboard3D::BillboardMode::YLocked, alpha_cutout: true, nearest_filter: true
        )
      end

      if @sk_face.valid?
        f_off = LAYER_PARALLAX_STEP * LAYER_IDX_FACE
        Citrine::Billboard3D.draw(
          cam, @sk_face, Vector3.new(nx * f_off, SKULL_CENTER_Y, nz * f_off), SKULL_LAYER_W, SKULL_LAYER_H,
          mode: Citrine::Billboard3D::BillboardMode::YLocked, alpha_cutout: true, nearest_filter: true
        )
      end
      nil
    end

    def draw_2d_extra : Nil
      if @has_vape && @state != QuestState::Completed
        Citrine.draw_text("VAPE ACQUIRED - RETURN TO SKULL", QUEST_BANNER_X, QUEST_BANNER_Y, QUEST_BANNER_FONT_SIZE, Palette::SKULL_QUEST_MINT)
      end
      nil
    end

    def on_exit : Nil
    end
  end
end
