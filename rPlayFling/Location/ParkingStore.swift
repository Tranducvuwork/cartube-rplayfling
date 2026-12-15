import Foundation
import CoreLocation
import MapKit
import Combine

@MainActor
class ParkingStore: NSObject, ObservableObject {
    static let shared = ParkingStore()

    @Published var parkedLocation: CLLocationCoordinate2D?
    @Published var parkedDate: Date?
    @Published var isTrackingLocation = false

    private let locationManager = CLLocationManager()
    private var lastKnownLocation: CLLocation?
    private let parkKey = "rPlayFling.parking.location"

    private override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        loadSavedLocation()
    }

    func requestLocationPermission() {
        locationManager.requestWhenInUseAuthorization()
    }

    func startTracking() {
        guard CLLocationManager.locationServicesEnabled() else { return }
        isTrackingLocation = true
        locationManager.startUpdatingLocation()
    }

    func stopTracking() {
        isTrackingLocation = false
        locationManager.stopUpdatingLocation()
    }

    func saveCurrentLocationAsParked() {
        guard let location = lastKnownLocation else { return }
        parkedLocation = location.coordinate
        parkedDate = Date()
        saveLocation(coordinate: location.coordinate)
        AppLogger.shared.log("Parking saved at \(location.coordinate.latitude), \(location.coordinate.longitude)")
    }

    func saveLastKnownLocation() {
        guard let location = lastKnownLocation else { return }
        parkedLocation = location.coordinate
        parkedDate = Date()
        saveLocation(coordinate: location.coordinate)
    }

    func clearParking() {
        parkedLocation = nil
        parkedDate = nil
        UserDefaults.standard.removeObject(forKey: parkKey)
    }

    func openInMaps() {
        guard let coord = parkedLocation else { return }
        let placemark = MKPlacemark(coordinate: coord)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = "Parked Car"
        mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
    }

    private func saveLocation(coordinate: CLLocationCoordinate2D) {
        let dict: [String: Double] = [
            "lat": coordinate.latitude,
            "lon": coordinate.longitude
        ]
        UserDefaults.standard.set(dict, forKey: parkKey)
    }

    private func loadSavedLocation() {
        guard let dict = UserDefaults.standard.dictionary(forKey: parkKey) as? [String: Double],
              let lat = dict["lat"], let lon = dict["lon"]
        else { return }
        parkedLocation = CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }
}

extension ParkingStore: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        lastKnownLocation = locations.last
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            startTracking()
        default:
            stopTracking()
        }
    }
}
