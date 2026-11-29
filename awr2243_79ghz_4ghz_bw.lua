-- ============================================================================
-- TI mmWave Studio Lua Configuration Script: AWR2243BOOST + DCA1000EVM
-- Mode: 77-81 GHz Full 4.0 GHz Bandwidth (37.5 mm Native Range Resolution)
--       with External 1PPS / GPS Hardware Triggering (SYNC_IN Pin P2.9)
-- ============================================================================
-- Usage in TI mmWave Studio:
--   1. Connect AWR2243BOOST + DCA1000EVM via USB & Gigabit Ethernet (192.168.33.30)
--   2. Update BSS_FW and MSS_FW paths below to match your TI DFP installation
--   3. Click "Run!" in mmWave Studio Lua Shell and browse to this file
-- ============================================================================

-- 1. Firmware Paths (Update to match your TI mmWave DFP installation folder)
BSS_FW = "C:\\ti\\mmwave_dfp_02_02_04_00\\rf_eval\\rf_eval_firmware\\radarss\\xwr22xx_radarss.bin"
MSS_FW = "C:\\ti\\mmwave_dfp_02_02_04_00\\rf_eval\\rf_eval_firmware\\masterss\\xwr22xx_masterss.bin"

-- 2. Reset & SOP2 Configuration
ar1.FullReset()
ar1.SOPControl(2)
RSTD.Sleep(1000)

-- 3. RS232 Connection (Verify COM port in Windows Device Manager -> XDS110 Class Application/User UART)
COM_PORT = 4
BAUD_RATE = 921600
ar1.Connect(COM_PORT, BAUD_RATE, 1000)
RSTD.Sleep(500)

-- 4. Download BSS & MSS Firmware + SPI Connect
ar1.DownloadBSSFw(BSS_FW)
RSTD.Sleep(1000)
ar1.DownloadMSSFw(MSS_FW)
RSTD.Sleep(1000)
ar1.PowerOn(0, 1000, 0, 0)
RSTD.Sleep(1000)
ar1.RfEnable()
RSTD.Sleep(1000)

-- 5. Channel & ADC Configuration (3 TX, 4 RX, Complex 1x 16-bit I/Q)
-- Enable RX0, RX1, RX2, RX3 (mask = 15) and TX0, TX1, TX2 (mask = 7)
ar1.ChanNAdcConfig(1, 1, 1, 1, 1, 1, 1, 2, 1, 0)
ar1.LPModConfig(0, 0)
ar1.RfInit()
RSTD.Sleep(1000)

-- 6. LVDS & Data Path Configuration (4-Lane LVDS to DCA1000EVM)
ar1.DataPathConfig(513, 1216644097, 0)
ar1.LvdsClkConfig(1, 1)
ar1.LVDSLaneConfig(0, 1, 1, 1, 1, 1, 0, 0)

-- 7. Full 4.0 GHz Bandwidth Chirp Profile (77.00 GHz -> 81.00 GHz)
--    Start Freq:        77.00 GHz
--    Idle Time:         7.00 us
--    ADC Start Time:    4.00 us
--    Ramp End Time:     54.00 us
--    Freq Slope:        80.00 MHz/us -> 50.0 us * 80 MHz/us = 4,000 MHz (4.0 GHz)
--    ADC Samples:       512 samples @ 10,240 ksps (50.0 us active sampling window)
--    Native Range Res:  c / (2 * 4.0 GHz) = 37.5 mm (1.47 in)
--    Max Unambig Range: (10.24 MHz * c) / (2 * 80 MHz/us) = 19.2 m (~63 ft)
--    (Note: Reduce slope to 50.0 MHz/us & ramp to 80 us for >100 ft / 30.5 m max range)
ar1.ProfileConfig(
    0,          -- Profile ID 0
    77.00,      -- Start Frequency (GHz)
    7.00,       -- Idle Time (us)
    4.00,       -- ADC Valid Start Time (us)
    54.00,      -- Ramp End Time (us)
    0, 0, 0, 0, -- TX Phase Shifters (0 deg)
    80.00,      -- Frequency Slope (MHz/us) -> 4.0 GHz total sweep
    0.0,        -- TX Start Time (us)
    512,        -- Number of ADC Samples per Chirp
    10240,      -- Digital Sampling Rate (ksps)
    0,          -- HPF1 Corner Freq (175 kHz)
    0,          -- HPF2 Corner Freq (350 kHz)
    36          -- RX Gain (36 dB)
)

-- 8. TDM-MIMO Chirp Definitions (TX0, TX1, TX2 sequential firing for virtual 12-element array)
ar1.ChirpConfig(0, 0, 0, 0, 0, 0, 0, 1, 0, 0) -- Chirp 0: TX0 active
ar1.ChirpConfig(1, 1, 0, 0, 0, 0, 0, 0, 1, 0) -- Chirp 1: TX1 active
ar1.ChirpConfig(2, 2, 0, 0, 0, 0, 0, 0, 0, 1) -- Chirp 2: TX2 active

-- 9. Hardware-Triggered Frame Configuration (SYNC_IN Pin P2.9 from simpleRTK3B 1PPS/Timepulse)
--    Trigger Select = 2 (Hardware Trigger on rising edge of SYNC_IN)
--    Chirps per Frame = 32 loops * 3 TX chirps = 96 chirps/frame
--    Frame Periodicity = 50.0 ms (20 Hz frame rate, synchronized to RTK GNSS epoch)
ar1.FrameConfig(
    0,      -- Start Chirp Index
    2,      -- End Chirp Index
    0,      -- Number of Frames (0 = Infinite continuous streaming until StopFrame)
    32,     -- Number of Chirp Loops per Frame
    50.0,   -- Frame Periodicity (ms) -> 20 Hz
    0.0,    -- Trigger Delay (us)
    0,      -- Dummy Chirps
    2       -- Trigger Select: 1 = Software Trigger, 2 = Hardware Trigger (SYNC_IN P2.9)
)

-- 10. Configure DCA1000EVM Gigabit Ethernet UDP Packet Stream -> Jetson (192.168.33.30:4098)
ar1.SelectCaptureDevice("DCA1000")
ar1.CaptureCardConfig_EthInit("192.168.33.30", "192.168.33.180", "12:34:56:78:90:12", 4096, 4098)
ar1.CaptureCardConfig_Mode(1, 2, 1, 2, 3, 30)
ar1.CaptureCardConfig_PacketDelay(25)
RSTD.Sleep(500)

-- 11. Arm DCA1000EVM Capture & Start Hardware-Triggered Radar Framing
ar1.StartFrame()
print("AWR2243BOOST Armed: 77-81 GHz (4.0 GHz BW) waiting for Hardware SYNC_IN pulses -> UDP 192.168.33.30:4098")
