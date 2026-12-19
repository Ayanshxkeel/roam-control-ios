#!/usr/bin/env bash
set -euo pipefail
root_dir="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root_dir"
regression_tmp="$(mktemp -d "${TMPDIR:-/tmp}/roam-regressions.XXXXXX")"
trap 'rm -rf "$regression_tmp"' EXIT
compile_run() {
  local suite="$1"
  shift
  xcrun swiftc -parse-as-library "$@" -o "$regression_tmp/$suite"
  "$regression_tmp/$suite"
}
compile_run banners Waypoint/Services/BannerSwipe.swift tests/BannerSwipeTests.swift
compile_run accounts Waypoint/Models/SelectedCoordinate.swift Waypoint/Services/AccountStore.swift Waypoint/Services/AccountStore+Actions.swift tests/AccountOfflineTests.swift
compile_run queue Waypoint/Services/QueuedWorkToken.swift Waypoint/Services/DeviceOperationQueue.swift tests/DeviceOperationQueueTests.swift
compile_run driving Waypoint/Services/DrivingProfile.swift tests/DrivingProfileTests.swift
compile_run impact Waypoint/Services/ImpactSpikeRule.swift tests/ImpactSpikeTests.swift
compile_run emergency Waypoint/Services/EmergencyContactStore.swift Waypoint/Services/EmergencyTone.swift Waypoint/Services/EmergencyCountdown.swift tests/EmergencyContactTests.swift
compile_run tone Waypoint/Services/EmergencyTone.swift tests/EmergencyToneTests.swift
compile_run bus Waypoint/Services/BusSimulationSchedule.swift tests/BusSimulationTests.swift
compile_run flight Waypoint/Services/FlightPath.swift tests/FlightPathTests.swift
compile_run photos Waypoint/Services/ImageThumbnail.swift tests/ImageThumbnailTests.swift
compile_run pairing Waypoint/Services/PairingPayload.swift tests/PairingPayloadTests.swift
compile_run wireless Waypoint/Services/WirelessLaunch.swift tests/WirelessLaunchTests.swift
compile_run local-pairing Waypoint/Services/LocalPairingEndpoint.swift tests/LocalPairingTests.swift
compile_run local-ready Waypoint/Services/LocalLinkReadiness.swift tests/LocalLinkReadinessTests.swift
compile_run local-packet RoamTunnel/LocalPacket.swift tests/LocalPacketTests.swift
compile_run route Waypoint/Services/RouteGeometry.swift tests/RouteGeometryTests.swift
compile_run stop-coordinator Waypoint/Services/SimulationStopCoordinator.swift tests/SimulationStopCoordinatorTests.swift
compile_run stop Waypoint/Services/SimulationStopGate.swift tests/SimulationStopGateTests.swift
compile_run timing Waypoint/Services/TripTiming.swift tests/TripTimingTests.swift
compile_run icons Waypoint/Models/TravelPin.swift tests/TravelPinTests.swift
compile_run walking Waypoint/Models/SelectedCoordinate.swift Waypoint/Services/WalkingMovement.swift tests/WalkingMovementTests.swift
python3 -B tests/test_iphone_install.py
npm test --prefix backend/vercel
