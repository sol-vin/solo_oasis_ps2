require "citrine/importers/fluorite_media"

module SoloOasisAssetTools
  # Project-specific binary timeline & multi-bus audio sequence compiler (`CSEQ` v1 + `.cas` / `.vag`)
  # used to import Godot 4 `AnimationPlayer` and `Path3D` sequences from `soupjam_2026`.
  #
  # Binary `CSEQ` v1 Layout (Little-Endian, 4-byte aligned throughout for zero-copy PS2 EE reads):
  #   Header (16 bytes):
  #     +0..3  : Magic "CSEQ"
  #     +4..5  : Version (UInt16 = 1)
  #     +6..7  : Flags (UInt16: bit 0 = loop)
  #     +8..11 : Duration in seconds (Float32)
  #     +12..13: Track count (UInt16)
  #     +14..15: Cue count (UInt16)
  #   Track Table (track_count * 16 bytes):
  #     +0..3  : Target FNV-1a hash or numeric ID (UInt32)
  #     +4     : TrackKind (UInt8)
  #     +5     : Reserved (UInt8 = 0)
  #     +6..7  : Keyframe count (UInt16)
  #     +8..11 : Byte offset to Float32[key_count] timestamps (UInt32)
  #     +12..15: Byte offset to packed keyframe values (UInt32)
  #   Cue Table (cue_count * 12 bytes, sorted ascending by time):
  #     +0..3  : Timestamp in seconds (Float32)
  #     +4..7  : Cue ID / hash (UInt32)
  #     +8..11 : Cue parameter (Float32)
  #   Payload Data:
  #     4-byte aligned Float32 timestamp arrays and typed value arrays.
  module TimelineBaker
    alias AudioDsp = Citrine::Importers::AudioDsp
    alias SoundImporter = Citrine::Importers::SoundImporter
    alias SoundAsset = Citrine::Importers::SoundAsset

    MAGIC   = "CSEQ"
    VERSION = 1_u16

    FLAG_LOOP = 0x0001_u16

    enum TrackKind : UInt8
      FloatLinear = 0
      FloatStep   = 1
      FloatCubic  = 2
      Vec3Linear  = 3
      Vec3Step    = 4
      Vec3Cubic   = 5
      IntStep     = 6
      BoolStep    = 7
      ColorLinear = 8
      ColorStep   = 9
    end

    record CueSpec,
      time : Float32,
      cue_id : UInt32,
      param : Float32 = 0.0_f32

    class TrackSpec
      property target_name : String
      property target_id : UInt32
      property kind : TrackKind
      property times : Array(Float32)
      property floats : Array(Float32) # 1 per key for Float*, 3 per key for Vec3*
      property ints : Array(Int32)     # 1 per key for IntStep / BoolStep (0 or 1)
      property colors : Array(UInt32)  # 1 per key packed 0xAABBGGRR (PS2 RGBA32) for Color*

      def initialize(
        @target_name : String,
        @kind : TrackKind,
        @times : Array(Float32) = [] of Float32,
        @floats : Array(Float32) = [] of Float32,
        @ints : Array(Int32) = [] of Int32,
        @colors : Array(UInt32) = [] of UInt32,
        target_id : UInt32? = nil,
      )
        @target_id = target_id || TimelineBaker.hash_target(@target_name)
      end

      def key_count : Int32
        @times.size
      end
    end

    class TimelineSpec
      property duration : Float32
      property loop_timeline : Bool
      property tracks : Array(TrackSpec)
      property cues : Array(CueSpec)

      def initialize(
        @duration : Float32,
        @loop_timeline : Bool = false,
        @tracks : Array(TrackSpec) = [] of TrackSpec,
        @cues : Array(CueSpec) = [] of CueSpec,
      )
      end
    end

    record HeaderInfo,
      version : UInt16,
      flags : UInt16,
      duration : Float32,
      track_count : UInt16,
      cue_count : UInt16

    # Standard 32-bit FNV-1a hash matching runtime `SoloOasis::SequencePlayer.hash_target`.
    def self.hash_target(name : String) : UInt32
      h = 0x811C9DC5_u32
      name.each_byte do |b|
        h = (h ^ b.to_u32) &* 0x01000193_u32
      end
      h
    end

    # Packs RGBA bytes (0..255) into 32-bit little-endian `0xAABBGGRR`.
    def self.pack_rgba(r : UInt8, g : UInt8, b : UInt8, a : UInt8 = 255_u8) : UInt32
      r.to_u32 | (g.to_u32 << 8) | (b.to_u32 << 16) | (a.to_u32 << 24)
    end

    # Encodes a `TimelineSpec` into compact 4-byte aligned `CSEQ` binary bytes.
    def self.encode(spec : TimelineSpec) : Bytes
      sorted_cues = spec.cues.sort_by(&.time)
      t_count = spec.tracks.size
      c_count = sorted_cues.size

      header_bytes = 16
      tracks_table_bytes = t_count * 16
      cues_table_bytes = c_count * 12
      payload_start = header_bytes + tracks_table_bytes + cues_table_bytes

      payload_io = IO::Memory.new
      track_offsets = Array(Tuple(UInt32, UInt32)).new(t_count)

      spec.tracks.each do |tr|
        k_cnt = tr.key_count
        t_off = (payload_start + payload_io.pos).to_u32
        k_cnt.times do |i|
          payload_io.write_bytes(tr.times[i], IO::ByteFormat::LittleEndian)
        end

        v_off = (payload_start + payload_io.pos).to_u32
        case tr.kind
        when TrackKind::FloatLinear, TrackKind::FloatStep, TrackKind::FloatCubic
          k_cnt.times do |i|
            v = tr.floats[i]? || 0.0_f32
            payload_io.write_bytes(v, IO::ByteFormat::LittleEndian)
          end
        when TrackKind::Vec3Linear, TrackKind::Vec3Step, TrackKind::Vec3Cubic
          k_cnt.times do |i|
            base = i * 3
            vx = tr.floats[base]? || 0.0_f32
            vy = tr.floats[base + 1]? || 0.0_f32
            vz = tr.floats[base + 2]? || 0.0_f32
            payload_io.write_bytes(vx, IO::ByteFormat::LittleEndian)
            payload_io.write_bytes(vy, IO::ByteFormat::LittleEndian)
            payload_io.write_bytes(vz, IO::ByteFormat::LittleEndian)
          end
        when TrackKind::IntStep, TrackKind::BoolStep
          k_cnt.times do |i|
            iv = tr.ints[i]? || 0
            payload_io.write_bytes(iv, IO::ByteFormat::LittleEndian)
          end
        when TrackKind::ColorLinear, TrackKind::ColorStep
          k_cnt.times do |i|
            cv = tr.colors[i]? || 0xFFFFFFFF_u32
            payload_io.write_bytes(cv, IO::ByteFormat::LittleEndian)
          end
        end

        while (payload_io.pos & 3) != 0
          payload_io.write_byte(0_u8)
        end
        track_offsets << {t_off, v_off}
      end

      out = IO::Memory.new(payload_start + payload_io.pos)
      flags = spec.loop_timeline ? FLAG_LOOP : 0_u16

      out.write(MAGIC.to_slice)
      out.write_bytes(VERSION, IO::ByteFormat::LittleEndian)
      out.write_bytes(flags, IO::ByteFormat::LittleEndian)
      out.write_bytes(spec.duration, IO::ByteFormat::LittleEndian)
      out.write_bytes(t_count.to_u16, IO::ByteFormat::LittleEndian)
      out.write_bytes(c_count.to_u16, IO::ByteFormat::LittleEndian)

      spec.tracks.each_with_index do |tr, idx|
        t_off, v_off = track_offsets[idx]
        out.write_bytes(tr.target_id, IO::ByteFormat::LittleEndian)
        out.write_byte(tr.kind.value)
        out.write_byte(0_u8)
        out.write_bytes(tr.key_count.to_u16, IO::ByteFormat::LittleEndian)
        out.write_bytes(t_off, IO::ByteFormat::LittleEndian)
        out.write_bytes(v_off, IO::ByteFormat::LittleEndian)
      end

      sorted_cues.each do |cue|
        out.write_bytes(cue.time, IO::ByteFormat::LittleEndian)
        out.write_bytes(cue.cue_id, IO::ByteFormat::LittleEndian)
        out.write_bytes(cue.param, IO::ByteFormat::LittleEndian)
      end

      out.write(payload_io.to_slice)
      out.to_slice
    end

    def self.inspect_header(bytes : Bytes) : HeaderInfo
      raise "CSEQ buffer too small (#{bytes.size} bytes)" if bytes.size < 16
      raise "Invalid CSEQ magic" unless String.new(bytes[0, 4]) == MAGIC
      ver = IO::ByteFormat::LittleEndian.decode(UInt16, bytes[4, 2])
      flags = IO::ByteFormat::LittleEndian.decode(UInt16, bytes[6, 2])
      dur = IO::ByteFormat::LittleEndian.decode(Float32, bytes[8, 4])
      t_cnt = IO::ByteFormat::LittleEndian.decode(UInt16, bytes[12, 2])
      c_cnt = IO::ByteFormat::LittleEndian.decode(UInt16, bytes[14, 2])
      HeaderInfo.new(ver, flags, dur, t_cnt, c_cnt)
    end

    # -----------------------------------------------------------------------
    # Multi-Bus Offline Audio Timeline Mixer (with Studio DSP & Sidechaining)
    # -----------------------------------------------------------------------

    record AudioClipPlacement,
      source_path : String,
      start_time : Float32,
      start_offset : Float32 = 0.0_f32,
      end_offset : Float32 = 0.0_f32,
      gain_db : Float32 = 0.0_f32

    record VolumeAutomation,
      times : Array(Float32),
      db_values : Array(Float32),
      step : Bool = false do
      def gain_at(t : Float32, fallback_db : Float32) : Float32
        return db_to_linear(fallback_db) if @times.empty?
        if t <= @times[0]
          return db_to_linear(@db_values[0])
        end
        last_idx = @times.size - 1
        if t >= @times[last_idx]
          return db_to_linear(@db_values[last_idx])
        end

        lo = 0
        hi = last_idx
        while lo + 1 < hi
          mid = (lo + hi) >> 1
          if @times[mid] <= t
            lo = mid
          else
            hi = mid
          end
        end

        return db_to_linear(@db_values[lo]) if @step
        t0 = @times[lo]
        t1 = @times[hi]
        span = t1 - t0
        frac = span > 0.00001_f32 ? ((t - t0) / span) : 0.0_f32
        db = @db_values[lo] + (@db_values[hi] - @db_values[lo]) * frac
        db_to_linear(db)
      end

      private def db_to_linear(db : Float32) : Float32
        return 0.0_f32 if db <= -58.0_f32
        (10.0 ** (db.to_f64 / 20.0)).to_f32
      end
    end

    class AudioBusSpec
      property name : String
      property base_volume_db : Float32
      property clips : Array(AudioClipPlacement)
      property automation : VolumeAutomation?
      property dsp_chain : AudioDsp::Chain?
      property sidechain_from : String?
      property sidechain_compressor : AudioDsp::Compressor?

      def initialize(
        @name : String,
        @base_volume_db : Float32 = 0.0_f32,
        @clips : Array(AudioClipPlacement) = [] of AudioClipPlacement,
        @automation : VolumeAutomation? = nil,
        @dsp_chain : AudioDsp::Chain? = nil,
        @sidechain_from : String? = nil,
        @sidechain_compressor : AudioDsp::Compressor? = nil,
      )
      end
    end

    def self.decode_clip_f32(path : String, sample_rate : Int32) : Array(Float32)
      return [] of Float32 unless File.exists?(path)

      if path.downcase.ends_with?(".wav") && Process.find_executable("ffmpeg").nil?
        snd = SoundImporter.import_wav(File.read(path).to_slice)
        raw_f32 = AudioDsp.pcm_i16_to_f32(snd.pcm_samples)
        return resample_f32(raw_f32, snd.sample_rate, sample_rate)
      end

      out_io = IO::Memory.new
      args = [
        "-nostdin", "-v", "error",
        "-i", path,
        "-vn", "-ac", "1",
        "-ar", sample_rate.to_s,
        "-f", "f32le",
        "pipe:1",
      ]
      status = Process.run("ffmpeg", args, input: Process::Redirect::Close, output: out_io, error: Process::Redirect::Close)
      return [] of Float32 unless status.success?

      bytes = out_io.to_slice
      count = bytes.size // 4
      samples = Array(Float32).new(count)
      count.times do |i|
        samples << IO::ByteFormat::LittleEndian.decode(Float32, bytes[i * 4, 4])
      end
      samples
    end

    private def self.resample_f32(samples : Array(Float32), from_sr : Int32, to_sr : Int32) : Array(Float32)
      return samples if from_sr == to_sr || samples.empty?
      ratio = from_sr.to_f64 / to_sr.to_f64
      out_len = (samples.size.to_f64 / ratio).floor.to_i
      out = Array(Float32).new(out_len)
      out_len.times do |i|
        pos = i.to_f64 * ratio
        i0 = pos.floor.to_i
        frac = (pos - i0.to_f64).to_f32
        i1 = ::Math.min(i0 + 1, samples.size - 1)
        out << (samples[i0] + (samples[i1] - samples[i0]) * frac)
      end
      out
    end

    def self.mix_buses(
      duration_sec : Float32,
      buses : Array(AudioBusSpec),
      sample_rate : Int32 = 24000,
    ) : SoundAsset
      total_samples = ::Math.max(28, (duration_sec.to_f64 * sample_rate.to_f64).ceil.to_i)
      clip_cache = Hash(String, Array(Float32)).new
      bus_buffers = Hash(String, Array(Float32)).new

      buses.each do |bus|
        buf = Array(Float32).new(total_samples, 0.0_f32)
        bus.clips.each do |clip|
          pcm = clip_cache[clip.source_path] ||= decode_clip_f32(clip.source_path, sample_rate)
          next if pcm.empty?

          src_start = ::Math.max(0, (clip.start_offset * sample_rate.to_f32).round.to_i)
          src_trim_end = (clip.end_offset * sample_rate.to_f32).round.to_i
          src_end = pcm.size - ::Math.max(0, src_trim_end)
          next if src_start >= src_end

          dst_start = ::Math.max(0, (clip.start_time * sample_rate.to_f32).round.to_i)
          next if dst_start >= total_samples

          clip_gain = clip.gain_db <= -58.0_f32 ? 0.0_f32 : (10.0 ** (clip.gain_db.to_f64 / 20.0)).to_f32
          copy_len = ::Math.min(src_end - src_start, total_samples - dst_start)

          fade_len = ::Math.min(copy_len // 2, ::Math.max(1, (sample_rate * 4) // 1000))
          k = 0
          while k < copy_len
            s = pcm[src_start + k] * clip_gain
            if k < fade_len
              s *= (k.to_f32 / fade_len.to_f32)
            elsif k >= copy_len - fade_len
              s *= ((copy_len - 1 - k).to_f32 / fade_len.to_f32)
            end
            buf[dst_start + k] += s
            k += 1
          end
        end

        if auto = bus.automation
          inv_sr = 1.0_f32 / sample_rate.to_f32
          pos = 0
          g_cur = auto.gain_at(0.0_f32, bus.base_volume_db)
          while pos < total_samples
            blk_end = ::Math.min(total_samples, pos + 64)
            g_next = auto.gain_at(blk_end.to_f32 * inv_sr, bus.base_volume_db)
            step_g = (g_next - g_cur) / (blk_end - pos).to_f32
            g = g_cur
            k = pos
            while k < blk_end
              buf[k] *= g
              g += step_g
              k += 1
            end
            g_cur = g_next
            pos = blk_end
          end
        elsif bus.base_volume_db.abs > 0.01_f32
          base_g = bus.base_volume_db <= -58.0_f32 ? 0.0_f32 : (10.0 ** (bus.base_volume_db.to_f64 / 20.0)).to_f32
          total_samples.times { |i| buf[i] *= base_g }
        end

        bus_buffers[bus.name] = buf
      end

      buses.each do |bus|
        if chain = bus.dsp_chain
          if buf = bus_buffers[bus.name]?
            chain.process!(buf, sample_rate)
          end
        end
      end

      buses.each do |bus|
        if sc_name = bus.sidechain_from
          if (target_buf = bus_buffers[bus.name]?) && (sc_buf = bus_buffers[sc_name]?)
            comp = bus.sidechain_compressor || AudioDsp::Compressor.new(
              threshold_db: -26.0_f32,
              ratio: 5.0_f32,
              attack_ms: 4.0_f32,
              release_ms: 260.0_f32
            )
            comp.process_with_sidechain!(target_buf, sc_buf, sample_rate)
          end
        end
      end

      master = Array(Float32).new(total_samples, 0.0_f32)
      bus_buffers.each_value do |buf|
        i = 0
        while i < total_samples
          master[i] += buf[i]
          i += 1
        end
      end

      pcm_i16 = AudioDsp.pcm_f32_to_i16(master)
      SoundAsset.new(sample_rate, 1, 16, pcm_i16)
    end
  end
end
