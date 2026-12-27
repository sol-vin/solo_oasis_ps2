require "spec"
require "../tools/timeline_baker"

describe "Solo Oasis PS2 — TimelineBaker & Physical DVD Contiguity Verification" do
  describe SoloOasisAssetTools::TimelineBaker do
    it "encodes 4-byte aligned CSEQ v1 binary timelines for soupjam_2026 rooms" do
      spec = SoloOasisAssetTools::TimelineBaker::TimelineSpec.new(
        duration: 1367.37_f32,
        loop_timeline: false,
        tracks: [
          SoloOasisAssetTools::TimelineBaker::TrackSpec.new("trump:pos", SoloOasisAssetTools::TimelineBaker::TrackKind::Vec3Linear, times: [0.0_f32, 10.0_f32], floats: [1.0_f32, 2.0_f32, 3.0_f32, 4.0_f32, 5.0_f32, 6.0_f32]),
          SoloOasisAssetTools::TimelineBaker::TrackSpec.new("trump:frame", SoloOasisAssetTools::TimelineBaker::TrackKind::IntStep, times: [0.0_f32, 5.0_f32], ints: [0, 7]),
          SoloOasisAssetTools::TimelineBaker::TrackSpec.new("trump:flip_h", SoloOasisAssetTools::TimelineBaker::TrackKind::BoolStep, times: [0.0_f32, 5.0_f32], ints: [0, 1]),
          SoloOasisAssetTools::TimelineBaker::TrackSpec.new("bill1:alpha", SoloOasisAssetTools::TimelineBaker::TrackKind::FloatLinear, times: [0.0_f32, 1.0_f32], floats: [0.0_f32, 1.0_f32]),
        ]
      )
      bytes = SoloOasisAssetTools::TimelineBaker.encode(spec)
      (bytes.size % 4).should eq(0)
      hdr = SoloOasisAssetTools::TimelineBaker.inspect_header(bytes)
      hdr.version.should eq(1_u16)
      hdr.track_count.should eq(4_u16)
      hdr.duration.should be_close(1367.37_f32, 0.01_f32)
    end
  end

  describe "Physical ISO9660 & CPA1 Contiguous Per-Room DVD Layout" do
    it "packs GLOBAL.PAK + R00.PAK..R31.PAK into 33 unbroken zero-gap LBA blocks with [OVL < Static < CAS] ordering" do
      iso_path = ENV["SOLO_OASIS_ISO"]? || File.expand_path("../solo_oasis_ps2.iso", __DIR__)
      File.exists?(iso_path).should be_true
      iso_size = File.size(iso_path)
      (iso_size % 2048).should eq(0)

      File.open(iso_path, "rb") do |f|
        # 1. Read ISO9660 Primary Volume Descriptor at LBA 16
        pvd = Bytes.new(2048)
        f.seek(16_i64 * 2048_i64)
        f.read_fully(pvd)
        pvd[0].should eq(1_u8)
        String.new(pvd[1, 5]).should eq("CD001")

        # Root directory record sits at PVD offset 156
        root_lba = IO::ByteFormat::LittleEndian.decode(UInt32, pvd[158, 4])
        root_len = IO::ByteFormat::LittleEndian.decode(UInt32, pvd[166, 4])
        root_dir = Bytes.new(root_len.to_i)
        f.seek(root_lba.to_i64 * 2048_i64)
        f.read_fully(root_dir)

        # Parse all root ISO9660 file extents
        extents = Hash(String, Tuple(UInt32, UInt32)).new
        pos = 0
        while pos < root_dir.size
          rec_len = root_dir[pos].to_i
          if rec_len == 0
            # Advance to next 2048-byte sector boundary
            next_sec = ((pos // 2048) + 1) * 2048
            break if next_sec >= root_dir.size
            pos = next_sec
            next
          end
          ext_lba = IO::ByteFormat::LittleEndian.decode(UInt32, root_dir[pos + 2, 4])
          ext_bytes = IO::ByteFormat::LittleEndian.decode(UInt32, root_dir[pos + 10, 4])
          name_len = root_dir[pos + 32].to_i
          if name_len > 0
            raw_name = String.new(root_dir[pos + 33, name_len])
            clean_name = raw_name.split(';').first.upcase
            extents[clean_name] = {ext_lba, ext_bytes}
          end
          pos += rec_len
        end

        extents.has_key?("DISC.TOC").should be_true
        extents.has_key?("GLOBAL.PAK").should be_true

        g_lba, g_bytes = extents["GLOBAL.PAK"]
        prev_end_lba = g_lba + ((g_bytes + 2047_u32) // 2048_u32) - 1_u32

        # 2. Verify all 32 rooms (`R00.PAK` .. `R31.PAK`) sit end-to-end with ZERO sector gaps!
        32.times do |ri|
          pak_name = sprintf("R%02d.PAK", ri)
          extents.has_key?(pak_name).should be_true
          r_lba, r_bytes = extents[pak_name]
          r_sectors = (r_bytes + 2047_u32) // 2048_u32

          # Exact zero-gap contiguity from previous zone!
          r_lba.should eq(prev_end_lba + 1_u32)
          prev_end_lba = r_lba + r_sectors - 1_u32

          # Inspect CPA1 header & TOC inside this room's `.PAK`
          hdr = Bytes.new(32)
          f.seek(r_lba.to_i64 * 2048_i64)
          f.read_fully(hdr)
          String.new(hdr[0, 4]).should eq("CPA1")
          entry_cnt = IO::ByteFormat::LittleEndian.decode(UInt32, hdr[8, 4]).to_i
          entry_cnt.should be >= 3 # At least OVL + room.cbm + world.ccol

          toc_bytes = Bytes.new(entry_cnt * 64)
          f.read_fully(toc_bytes)

          ovl_sectors = [] of UInt32
          static_sectors = [] of UInt32
          stream_sectors = [] of UInt32

          entry_cnt.times do |ei|
            eb = ei * 64
            off_sec = IO::ByteFormat::LittleEndian.decode(UInt32, toc_bytes[eb + 4, 4])
            kind = toc_bytes[eb + 14]
            if kind == 8_u8 # KIND_OVL
              ovl_sectors << off_sec
            elsif kind == 4_u8 || kind == 6_u8 # KIND_CAS / KIND_CVF
              stream_sectors << off_sec
            else
              static_sectors << off_sec
            end
          end

          # Every room MUST contain its COV1 overlay first, followed by static assets, followed by `.cas` stream(s)
          ovl_sectors.size.should eq(1)
          static_sectors.should_not be_empty
          ovl_sectors.max.should be < static_sectors.min
          if !stream_sectors.empty?
            static_sectors.max.should be < stream_sectors.min
          end
        end
      end
    end
  end
end
