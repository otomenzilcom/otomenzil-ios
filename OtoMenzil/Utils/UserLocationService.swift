import CoreLocation
import Foundation
import Observation

enum UserLocationFeedback {
    case success(latitude: Double, longitude: Double)
    case denied
    case timeout
    case outsideTurkey
    case unavailable(String)
}

@Observable
final class UserLocationService: NSObject, CLLocationManagerDelegate {
    var coordinate: CLLocationCoordinate2D?
    var authorizationDenied = false
    var outsideTurkey = false
    var isLoading = false
    var locationUnavailable = false

    private let manager = CLLocationManager()
    private var timeoutTask: Task<Void, Never>?
    private var feedbackHandler: ((UserLocationFeedback) -> Void)?
    private var pendingFeedback = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    }

    func request() {
        request(withFeedback: false, handler: nil)
    }

    func request(withFeedback: Bool, handler: ((UserLocationFeedback) -> Void)? = nil) {
        locationUnavailable = false
        authorizationDenied = false
        outsideTurkey = false
        pendingFeedback = withFeedback
        feedbackHandler = handler

        switch manager.authorizationStatus {
        case .notDetermined:
            isLoading = true
            startTimeout()
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            isLoading = true
            startTimeout()
            manager.requestLocation()
        case .denied, .restricted:
            authorizationDenied = true
            finishLoading()
            coordinate = nil
            deliverFeedback(.denied)
        @unknown default:
            finishLoading()
            deliverFeedback(.unavailable("Konum servisi kullanılamıyor."))
        }
    }

    private func startTimeout() {
        timeoutTask?.cancel()
        timeoutTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 15_000_000_000)
            guard !Task.isCancelled else { return }
            if isLoading && coordinate == nil && !authorizationDenied {
                isLoading = false
                locationUnavailable = true
                deliverFeedback(.timeout)
            }
        }
    }

    private func finishLoading() {
        timeoutTask?.cancel()
        timeoutTask = nil
        isLoading = false
    }

    private func deliverFeedback(_ result: UserLocationFeedback) {
        guard pendingFeedback else { return }
        pendingFeedback = false
        feedbackHandler?(result)
        feedbackHandler = nil
    }

    private func isInTurkey(_ coordinate: CLLocationCoordinate2D) -> Bool {
        (35.5 ... 42.5).contains(coordinate.latitude) && (25.0 ... 45.0).contains(coordinate.longitude)
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            authorizationDenied = false
            isLoading = true
            startTimeout()
            manager.requestLocation()
        case .denied, .restricted:
            authorizationDenied = true
            finishLoading()
            coordinate = nil
            deliverFeedback(.denied)
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let coordinate = locations.last?.coordinate else { return }
        finishLoading()
        locationUnavailable = false

        let inTurkey = isInTurkey(coordinate)
        outsideTurkey = !inTurkey
        self.coordinate = inTurkey ? coordinate : nil

        if inTurkey {
            deliverFeedback(.success(latitude: coordinate.latitude, longitude: coordinate.longitude))
        } else {
            deliverFeedback(.outsideTurkey)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finishLoading()
        if coordinate == nil {
            locationUnavailable = true
            deliverFeedback(.unavailable(error.localizedDescription))
        }
    }
}
