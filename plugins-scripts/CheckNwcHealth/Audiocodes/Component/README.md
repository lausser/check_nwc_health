# Audiocodes Monitoring — OID Reference and Check Details

Monitoring checks for Audiocodes devices via SNMP. OIDs come from
AC-KPI-MIB, AC-SYSTEM-MIB, AC-MEDIA-MIB, AC-ALARM-MIB, AcBoard.my, and
Host_rfc2790.my (hrStorage/hrProcessor).

The checks are split into two groups: hardware/system checks (existing) and
SBC telephony checks (sbc-* modes).

---

## Scaling Factor (SBC media metrics)

Gauge32 in SNMP is integer-only. Audiocodes stores media quality metrics that
need decimal precision as integers with a **10x multiplier**. This applies to
MOS, packet loss, jitter, and delay. The code divides these values by 10 in
`init()` before any threshold checks or perfdata output.

| Metric | Raw SNMP value | After ÷10 | Unit |
|--------|---------------|-----------|------|
| MOS | 42 | 4.2 | score |
| Packet loss | 15 | 1.5 | % |
| Jitter | 155 | 15.5 | ms |
| Delay | 54 | 5.4 | ms |

**Note on packet loss:** The MIB DESCRIPTION says "in 0.01% units" which would
imply a 100x multiplier (divide by 100). Empirical testing with live device data
showed the same 10x multiplier as all other media metrics. The MIB description
appears to be wrong here. If you see packet loss values that look 10x too high,
this is where to look.

---

## Zero Value Semantics

Not all metrics treat zero the same way:

- **MOS = 0:** Invalid. The valid MOS range is 1.0–5.0 (raw: 10–50). A value
  of 0 means no MOS measurement is available, typically because there are no
  active calls. The MOS check is skipped entirely when both in and out are 0.

- **Packet loss = 0, Jitter = 0, Delay = 0:** Valid values. Zero means the
  respective quality problem is not present. These are checked normally.

- **License usage = 0:** Valid. Means the license feature is installed but
  not in use.

- **DSP utilization = 0:** Valid. No DSP resources in use.

- **Call failure counters = 0 (rate):** Valid. No failures in the current
  interval. The counters themselves are Counter64 (cumulative); `valdiff()`
  calculates per-second rates — a rate of 0.0 means no failures.

- **Cluster utilization = 0:** Valid if the cluster exists. If cluster OIDs
  are completely absent (undef), the device is likely not a clustered
  deployment and the check returns UNKNOWN.

---

# Hardware and System Checks

## CPU Usage

| OID | Numeric OID | MIB | Description |
|-----|-------------|-----|-------------|
| acKpiCpuStatsCurrentCpuCpuUtilization | 1.3.6.1.4.1.5003.15.2.4.1.2.1.2 | AC-KPI-MIB | Current CPU utilization (%) |
| hrProcessorLoad | 1.3.6.1.2.1.25.3.3.1.2 | Host_rfc2790 | Processor load (%) |
| acSysStateDataCpuUtilization | 1.3.6.1.4.1.5003.10.2.5.8 | AC-SYSTEM-MIB | Data CPU utilization (%) |
| acSysStateVoIpCpuUtilization | 1.3.6.1.4.1.5003.10.2.5.10 | AC-SYSTEM-MIB | VoIP CPU utilization (%) |

Historical/average (for trending, not alerting):

| OID | Numeric OID | MIB |
|-----|-------------|-----|
| acKpiCpuStatsIntervalCpuCpuUtilizationMax | 1.3.6.1.4.1.5003.15.2.4.2.2.1.3 | AC-KPI-MIB |
| acKpiCpuStatsIntervalCpuCpuUtilizationAvg | 1.3.6.1.4.1.5003.15.2.4.2.2.1.4 | AC-KPI-MIB |

---

## Main Memory Usage

| OID | Numeric OID | MIB | Description |
|-----|-------------|-----|-------------|
| acKpiSystemStatsCurrentGlobalMemoryUtilization | 1.3.6.1.4.1.5003.15.2.2.1.1 | AC-KPI-MIB | Current memory utilization (%) |
| acSysStateDataMemoryUtilization | 1.3.6.1.4.1.5003.10.2.5.9 | AC-SYSTEM-MIB | Data memory utilization (%) |
| acSysStateVoIpMemoryUtilization | 1.3.6.1.4.1.5003.10.2.5.11 | AC-SYSTEM-MIB | VoIP memory utilization (%) |
| hrMemorySize | 1.3.6.1.2.1.25.2.2 | Host_rfc2790 | Total memory size |
| hrStorageUsed | 1.3.6.1.2.1.25.2.3.1.6 | Host_rfc2790 | Storage used (filter by hrStorageType for RAM) |

Historical/average:

| OID | Numeric OID | MIB |
|-----|-------------|-----|
| acKpiSystemStatsIntervalGlobalMemoryUtilizationMax | 1.3.6.1.4.1.5003.15.2.2.2.1.2 | AC-KPI-MIB |
| acKpiSystemStatsIntervalGlobalMemoryUtilizationAvg | 1.3.6.1.4.1.5003.15.2.2.2.1.3 | AC-KPI-MIB |

---

## Disk Status

| OID | Numeric OID | MIB | Description |
|-----|-------------|-----|-------------|
| acKpiStorageStatsCurrentPartitionStorageUtilization | 1.3.6.1.4.1.5003.15.2.3.1.2.1.2 | AC-KPI-MIB | Current partition utilization (%) |
| acKpiStorageStatsCurrentPartitionStorageUsage | 1.3.6.1.4.1.5003.15.2.3.1.2.1.3 | AC-KPI-MIB | Current partition usage |
| hrStorageType | 1.3.6.1.2.1.25.2.3.1.2 | Host_rfc2790 | Storage type (use to filter for disk/filesystem) |
| hrStorageDescr | 1.3.6.1.2.1.25.2.3.1.3 | Host_rfc2790 | Storage description |
| hrStorageAllocationUnits | 1.3.6.1.2.1.25.2.3.1.4 | Host_rfc2790 | Allocation unit size |
| hrStorageSize | 1.3.6.1.2.1.25.2.3.1.5 | Host_rfc2790 | Total storage size |
| hrStorageUsed | 1.3.6.1.2.1.25.2.3.1.6 | Host_rfc2790 | Storage used |
| hrDiskStorageCapacity | 1.3.6.1.2.1.25.3.6.1.4 | Host_rfc2790 | Disk storage capacity |

Historical/average:

| OID | Numeric OID | MIB |
|-----|-------------|-----|
| acKpiStorageStatsIntervalPartitionStorageUtilizationMax | 1.3.6.1.4.1.5003.15.2.3.2.2.1.3 | AC-KPI-MIB |
| acKpiStorageStatsIntervalPartitionStorageUtilizationAvg | 1.3.6.1.4.1.5003.15.2.3.2.2.1.4 | AC-KPI-MIB |
| acKpiStorageStatsIntervalPartitionStorageUsageMax | 1.3.6.1.4.1.5003.15.2.3.2.2.1.6 | AC-KPI-MIB |
| acKpiStorageStatsIntervalPartitionStorageUsageAvg | 1.3.6.1.4.1.5003.15.2.3.2.2.1.5 | AC-KPI-MIB |

---

## Temperature Sensors

| OID | Numeric OID | MIB | Description |
|-----|-------------|-----|-------------|
| acSysStateTemperature | 1.3.6.1.4.1.5003.10.2.5.1 | AC-SYSTEM-MIB | System temperature |
| acSysModuleTemperature | 1.3.6.1.4.1.5003.10.4.21.1.11 | AC-SYSTEM-MIB | Per-module temperature |
| acBoardTemperatureAlarm | 1.3.6.1.4.1.5003.1.21.2.0.3 | AcBoard | Temperature alarm trap |

---

## Fan Status

| OID | Numeric OID | MIB | Description |
|-----|-------------|-----|-------------|
| acMediaTranscodingClusterEntitiesFanTrayStatus1 | 1.3.6.1.4.1.5003.4.16.21.1.19 | AC-MEDIA-MIB | Fan tray 1 status |
| acMediaTranscodingClusterEntitiesFanTrayStatus2 | 1.3.6.1.4.1.5003.4.16.21.1.20 | AC-MEDIA-MIB | Fan tray 2 status |
| acFanTrayAlarm | 1.3.6.1.4.1.5003.1.21.2.0.29 | AcBoard | Fan tray alarm trap |
| acSysFanTraySeverity | 1.3.6.1.4.1.5003.10.4.22.1.6 | AC-SYSTEM-MIB | Fan tray alarm severity |
| acSysFanTrayExistence | 1.3.6.1.4.1.5003.10.4.22.1.3 | AC-SYSTEM-MIB | Fan tray existence |
| acSysFanTrayFansConfiguredSpeed | 1.3.6.1.4.1.5003.10.4.22.1.7 | AC-SYSTEM-MIB | Configured fan speed |
| acSysFanTrayFansCurrentSpeed | 1.3.6.1.4.1.5003.10.4.22.1.8 | AC-SYSTEM-MIB | Current fan speed |
| acSysFanTrayFansStatus | 1.3.6.1.4.1.5003.10.4.22.1.9 | AC-SYSTEM-MIB | Fan status |

---

## Power Supply Status

| OID | Numeric OID | MIB | Description |
|-----|-------------|-----|-------------|
| acMediaTranscodingClusterEntitiesPowerSupplyStatus1 | 1.3.6.1.4.1.5003.4.16.21.1.21 | AC-MEDIA-MIB | Power supply 1 status |
| acMediaTranscodingClusterEntitiesPowerSupplyStatus2 | 1.3.6.1.4.1.5003.4.16.21.1.22 | AC-MEDIA-MIB | Power supply 2 status |
| acPowerSupplyAlarm | 1.3.6.1.4.1.5003.1.21.2.0.30 | AcBoard | Power supply alarm trap |
| acSysPowerSupplySeverity | 1.3.6.1.4.1.5003.10.4.23.1.6 | AC-SYSTEM-MIB | Power supply alarm severity |
| acSysPowerSupplyExistence | 1.3.6.1.4.1.5003.10.4.23.1.3 | AC-SYSTEM-MIB | Power supply existence |
| acSysPowerSupplyLEDs | 1.3.6.1.4.1.5003.10.4.23.1.5 | AC-SYSTEM-MIB | Power supply LED status |

---

## Active Alarms

The active alarm table (AC-ALARM-MIB) provides a snapshot of all currently
active alarms on the device. Each entry contains the alarm details below.

| OID | Numeric OID | Description |
|-----|-------------|-------------|
| acActiveAlarmTable | 1.3.6.1.4.1.5003.11.1.1 | Active alarm table |
| acActiveAlarmSequenceNumber | 1.3.6.1.4.1.5003.11.1.1.1.1 | Alarm sequence number (table index) |
| acActiveAlarmSysuptime | 1.3.6.1.4.1.5003.11.1.1.1.2 | Sysuptime when alarm was raised |
| acActiveAlarmTrapOID | 1.3.6.1.4.1.5003.11.1.1.1.3 | Trap OID that generated the alarm |
| acActiveAlarmDateAndTime | 1.3.6.1.4.1.5003.11.1.1.1.4 | Alarm date and time |
| acActiveAlarmName | 1.3.6.1.4.1.5003.11.1.1.1.5 | Alarm name |
| acActiveAlarmTextualDescription | 1.3.6.1.4.1.5003.11.1.1.1.6 | Alarm description text |
| acActiveAlarmSource | 1.3.6.1.4.1.5003.11.1.1.1.7 | Alarm source |
| acActiveAlarmSeverity | 1.3.6.1.4.1.5003.11.1.1.1.8 | Alarm severity |
| acActiveAlarmEventType | 1.3.6.1.4.1.5003.11.1.1.1.9 | Alarm event type |
| acActiveAlarmProbableCause | 1.3.6.1.4.1.5003.11.1.1.1.10 | Probable cause |

---

# SBC Telephony Checks

These checks target operational problems specific to Session Border
Controllers: capacity exhaustion, call failures, and media quality
degradation. All OIDs come from **AC-KPI-MIB**.

---

## sbc-license-usage

**Why monitor:** License exhaustion blocks new calls entirely — equivalent to
a service outage. At 100% usage, the SBC refuses new sessions for that
license type.

| OID | MIB Description | Syntax |
|-----|----------------|--------|
| acKpiLicenseStatsCurrentGlobalLicenseSbcSignalingUsage | SBC-SIGNALING license key usage (%) | Gauge32 |
| acKpiLicenseStatsCurrentGlobalLicenseSbcMediaUsage | SBC-MEDIA license key usage (%) | Gauge32 |
| acKpiLicenseStatsCurrentGlobalLicenseTranscodingUsage | CODER-TRANSCODING license key usage (%) | Gauge32 |
| acKpiLicenseStatsCurrentGlobalLicenseWebRTCUsage | WebRTC license key usage (%) | Gauge32 |
| acKpiLicenseStatsCurrentGlobalLicenseSipRecUsage | SIP-REC license key usage (%) | Gauge32 |

Thresholds: WARNING >80%, CRITICAL >90%.

---

## sbc-media-quality

**Why monitor:** Media quality directly determines whether calls are usable.
MOS is the primary composite quality indicator — it combines the effects of
packet loss, jitter, and delay into a single score. The individual metrics
are monitored in addition because they point to specific root causes:
packet loss causes choppy audio, jitter causes robotic voice, delay causes
talk-over.

All values are divided by 10 in `init()` (see Scaling Factor above).

| OID | MIB Description | Syntax | After ÷10 |
|-----|----------------|--------|-----------|
| acKpiMediaStatsCurrentGlobalMediaMOSIn | Inbound MOS on a scale from 1 to 5 | Gauge32 | 1.0–5.0 |
| acKpiMediaStatsCurrentGlobalMediaMOSOut | Outbound MOS on a scale from 1 to 5 | Gauge32 | 1.0–5.0 |
| acKpiMediaStatsCurrentGlobalMediaPacketLossIn | Inbound media packet loss (in 0.01% units) | Gauge32 | % |
| acKpiMediaStatsCurrentGlobalMediaPacketLossOut | Outbound media packet loss (in 0.01% units) | Gauge32 | % |
| acKpiMediaStatsCurrentGlobalMediaJitterIn | Inbound media jitter (msec) | Gauge32 | ms |
| acKpiMediaStatsCurrentGlobalMediaJitterOut | Outbound media jitter (msec) | Gauge32 | ms |
| acKpiMediaStatsCurrentGlobalMediaDelayIn | Inbound media delay (msec) | Gauge32 | ms |
| acKpiMediaStatsCurrentGlobalMediaDelayOut | Outbound media delay (msec) | Gauge32 | ms |

Thresholds (applied to worst of in/out):

| Metric | WARNING | CRITICAL |
|--------|---------|----------|
| MOS | < 3.8 | < 3.5 |
| Packet loss | > 1% | > 3% |
| Jitter | > 30 ms | > 50 ms |
| Delay | > 150 ms | > 250 ms |

---

## sbc-dsp-resources

**Why monitor:** DSP resources handle transcoding, DTMF, tone generation, and
media processing. When DSP capacity is exhausted, calls requiring any of these
functions fail. Transcoding allocation failures are an immediate indicator that
calls are being dropped due to DSP shortage.

| OID | MIB Description | Syntax |
|-----|----------------|--------|
| acKpiDspStatsCurrentGlobalDspResourceCurrentPercent | Percentage of DSP resources currently used | Gauge32 |
| acKpiDspStatsCurrentGlobalSbcTranscodingFailedAllocationTotal | Total number of failed transcoding resource allocations | Counter64 |

DSP utilization thresholds: WARNING >85%, CRITICAL >90%.
Transcoding failures: monitored as per-second rate via `valdiff()`, WARNING and
CRITICAL both at 0.0 (any failures trigger an alert).

---

## sbc-call-failures

**Why monitor:** These counters track calls that were rejected or dropped by the
SBC itself — each type indicates a specific class of problem. Monitoring them as
rates (per second) rather than cumulative totals makes alerts independent of the
check interval and comparable across time.

All counters are Counter64. `valdiff()` calculates per-second rates.
In and out directions are summed into a single rate per failure type.

| OID | MIB Description | Syntax |
|-----|----------------|--------|
| acKpiSbcCallStatsCurrentGlobalNoResourcesCallsInTotal | Inbound calls closed due to lack of internal resources | Counter64 |
| acKpiSbcCallStatsCurrentGlobalNoResourcesCallsOutTotal | Outbound calls closed due to lack of internal resources | Counter64 |
| acKpiSbcCallStatsCurrentGlobalAdmissionFailedCallsInTotal | Inbound calls closed due to admission control (CAC) | Counter64 |
| acKpiSbcCallStatsCurrentGlobalAdmissionFailedCallsOutTotal | Outbound calls closed due to admission control (CAC) | Counter64 |
| acKpiSbcCallStatsCurrentGlobalMediaBrokenConnectionCallsTotal | Calls failed due to broken media connection | Counter64 |
| acKpiSbcCallStatsCurrentGlobalMediaMismatchCallsInTotal | Inbound calls closed due to media mismatch | Counter64 |
| acKpiSbcCallStatsCurrentGlobalMediaMismatchCallsOutTotal | Outbound calls closed due to media mismatch | Counter64 |
| acKpiSbcCallStatsCurrentGlobalAbnormalTerminatedCallsInTotal | Abnormally terminated inbound calls (after connect) | Counter64 |
| acKpiSbcCallStatsCurrentGlobalAbnormalTerminatedCallsOutTotal | Abnormally terminated outbound calls (after connect) | Counter64 |

All failure type thresholds: WARNING 0.0/s, CRITICAL 0.0/s (any failures
trigger an alert). Adjust if your environment has a baseline of expected
failures.

What each failure type means in practice:

- **No resources:** SBC is out of internal capacity — blocking new calls.
- **Admission failed:** Call admission control (CAC) or license limit
  is rejecting calls.
- **Media broken:** One-way audio or dropped media path after call setup.
- **Media mismatch:** Codec negotiation failure between endpoints.
- **Abnormal terminated:** Unexpected call drop after the call was already
  connected.

---

## sbc-cluster-resources

**Why monitor:** In decomposed (clustered) SBC deployments, media and DSP
processing is distributed across cluster members. Utilization at 100% means the
cluster cannot accept further load. These OIDs are only populated on clustered
deployments — the check returns UNKNOWN on standalone devices.

| OID | MIB Description | Syntax |
|-----|----------------|--------|
| acKpiClusterStatsCurrentGlobalMediaClusterUtilization | Utilization of media resources in decomposed SBC architecture | Gauge32 |
| acKpiClusterStatsCurrentGlobalDspClusterUtilization | Utilization of DSP resources in decomposed SBC architecture | Gauge32 |

Thresholds: WARNING >80%, CRITICAL >90%.

---

## Document Generation

This documentation was generated with assistance from **Claude Code** using the **Claude Sonnet 4.5** model (claude-sonnet-4-5-20250929) on 2026-02-06.
