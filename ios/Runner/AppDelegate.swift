import CoreLocation
import Flutter
import LocalAuthentication
import MapKit
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let nearbyHandler = NearbyVenuesHandler()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    if let controller = window?.rootViewController as? FlutterViewController {
      let venueChannel = FlutterMethodChannel(
        name: "com.hikuzawa.shobunote/nearby_venues",
        binaryMessenger: controller.binaryMessenger
      )
      venueChannel.setMethodCallHandler { [weak self] call, result in
        guard let self = self else {
          result(nil)
          return
        }
        switch call.method {
        case "getCurrentLocation":
          self.nearbyHandler.getCurrentLocation(result: result)
        case "searchNearby":
          guard let args = call.arguments as? [String: Any],
                let keyword = args["keyword"] as? String,
                let lat = args["latitude"] as? Double,
                let lng = args["longitude"] as? Double else {
            result([])
            return
          }
          let radius = (args["radiusMeters"] as? Double) ?? 5000.0
          self.nearbyHandler.searchNearby(
            keyword: keyword,
            latitude: lat,
            longitude: lng,
            radiusMeters: radius,
            result: result
          )
        default:
          result(FlutterMethodNotImplemented)
        }
      }

      let bioChannel = FlutterMethodChannel(
        name: "com.hikuzawa.shobunote/biometrics",
        binaryMessenger: controller.binaryMessenger
      )
      bioChannel.setMethodCallHandler { call, result in
        switch call.method {
        case "canAuthenticate":
          let context = LAContext()
          var error: NSError?
          let ok = context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error)
          result(ok)
        case "authenticate":
          let args = call.arguments as? [String: Any]
          let reason = (args?["reason"] as? String) ?? "Unlock Shobu Note"
          let context = LAContext()
          var error: NSError?
          guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            result(false)
            return
          }
          context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, _ in
            DispatchQueue.main.async {
              result(success)
            }
          }
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

private final class NearbyVenuesHandler: NSObject, CLLocationManagerDelegate {
  private lazy var manager: CLLocationManager = {
    let m = CLLocationManager()
    m.desiredAccuracy = kCLLocationAccuracyHundredMeters
    m.delegate = self
    return m
  }()

  private var pendingLocationCallbacks: [FlutterResult] = []
  private var activeSearch: MKLocalSearch?

  func getCurrentLocation(result: @escaping FlutterResult) {
    let status = manager.authorizationStatus
    switch status {
    case .denied, .restricted:
      result(nil)
      return
    case .notDetermined:
      pendingLocationCallbacks.append(result)
      manager.requestWhenInUseAuthorization()
      scheduleTimeout()
    case .authorizedWhenInUse, .authorizedAlways:
      if let loc = manager.location, abs(loc.timestamp.timeIntervalSinceNow) < 120 {
        result(["latitude": loc.coordinate.latitude, "longitude": loc.coordinate.longitude])
        return
      }
      pendingLocationCallbacks.append(result)
      manager.requestLocation()
      scheduleTimeout()
    @unknown default:
      result(nil)
    }
  }

  private func scheduleTimeout() {
    DispatchQueue.main.asyncAfter(deadline: .now() + 8.0) { [weak self] in
      self?.resolveLocationCallbacks(with: nil)
    }
  }

  private func resolveLocationCallbacks(with payload: [String: Double]?) {
    guard !pendingLocationCallbacks.isEmpty else { return }
    let callbacks = pendingLocationCallbacks
    pendingLocationCallbacks.removeAll()
    for cb in callbacks {
      cb(payload)
    }
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    let status = manager.authorizationStatus
    if status == .authorizedWhenInUse || status == .authorizedAlways {
      if !pendingLocationCallbacks.isEmpty {
        manager.requestLocation()
      }
    } else if status == .denied || status == .restricted {
      resolveLocationCallbacks(with: nil)
    }
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    if let loc = locations.last {
      resolveLocationCallbacks(with: [
        "latitude": loc.coordinate.latitude,
        "longitude": loc.coordinate.longitude,
      ])
    } else {
      resolveLocationCallbacks(with: nil)
    }
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    resolveLocationCallbacks(with: nil)
  }

  func searchNearby(
    keyword: String,
    latitude: Double,
    longitude: Double,
    radiusMeters: Double,
    result: @escaping FlutterResult
  ) {
    activeSearch?.cancel()
    let center = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    let origin = CLLocation(latitude: latitude, longitude: longitude)
    let request = MKLocalSearch.Request()
    request.naturalLanguageQuery = keyword
    request.region = MKCoordinateRegion(
      center: center,
      latitudinalMeters: radiusMeters * 2,
      longitudinalMeters: radiusMeters * 2
    )
    let search = MKLocalSearch(request: request)
    activeSearch = search
    search.start { response, error in
      guard let response = response, error == nil else {
        DispatchQueue.main.async { result([]) }
        return
      }
      var items: [[String: Any]] = []
      var seenNames = Set<String>()
      for mapItem in response.mapItems {
        guard let name = mapItem.name?.trimmingCharacters(in: .whitespacesAndNewlines),
              !name.isEmpty,
              seenNames.insert(name).inserted else {
          continue
        }
        let loc = mapItem.placemark.location ?? CLLocation(
          latitude: mapItem.placemark.coordinate.latitude,
          longitude: mapItem.placemark.coordinate.longitude
        )
        let distKm = origin.distance(from: loc) / 1000.0
        items.append([
          "name": name,
          "distanceKm": (distKm * 10).rounded() / 10,
          "latitude": loc.coordinate.latitude,
          "longitude": loc.coordinate.longitude,
        ])
      }
      items.sort {
        (($0["distanceKm"] as? Double) ?? 999) < (($1["distanceKm"] as? Double) ?? 999)
      }
      let top = Array(items.prefix(8))
      DispatchQueue.main.async { result(top) }
    }
  }
}
