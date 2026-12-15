import CoreLocation
import Combine

final class DrivingDetector: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = DrivingDetector()

    @Published private(set) var isDriving = false

    private let locationManager = CLLocationManager()
    // 15 km/h = 4.17 m/s
    private let drivingSpeedThreshold: CLLocationSpeed = 4.17

    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        locationManager.distanceFilter = 10
        locationManager.activityType = .automotiveNavigation
        locationManager.allowsBackgroundLocationUpdates = false
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let speed = locations.last?.speed, speed >= 0 else { return }
        let moving = speed > drivingSpeedThreshold
        if isDriving != moving {
            DispatchQueue.main.async { self.isDriving = moving }
        }
    }

    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            manager.startUpdatingLocation()
        }
    }
}
