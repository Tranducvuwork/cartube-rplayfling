import CarPlay
import UIKit

class CarPlaySceneDelegate: NSObject, CPTemplateApplicationSceneDelegate {
    var interfaceController: CPInterfaceController?
    private var carPlayController: CarPlayController?

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = interfaceController
        interfaceController.delegate = self
        carPlayController = CarPlayController(interfaceController: interfaceController)
        carPlayController?.start()
        _ = DrivingDetector.shared  // start location updates when CarPlay connects
        AppLogger.shared.log("CarPlay connected")
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnect interfaceController: CPInterfaceController
    ) {
        carPlayController?.stop()
        carPlayController = nil
        self.interfaceController = nil
        AppLogger.shared.log("CarPlay disconnected")
    }

    // MARK: - CarPlay window for video
    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController,
        to window: CPWindow
    ) {
        // Only called for Video/Navigation entitlements; Driving Task uses the method above.
        self.interfaceController = interfaceController
        interfaceController.delegate = self
        carPlayController?.stop()
        carPlayController = CarPlayController(interfaceController: interfaceController)
        carPlayController?.carWindow = window
        carPlayController?.start()
        AppLogger.shared.log("CarPlay connected (window)")
    }
}

extension CarPlaySceneDelegate: CPInterfaceControllerDelegate {
    func templateWillAppear(_ aTemplate: CPTemplate, animated: Bool) {}
    func templateDidAppear(_ aTemplate: CPTemplate, animated: Bool) {}
    func templateWillDisappear(_ aTemplate: CPTemplate, animated: Bool) {}
    func templateDidDisappear(_ aTemplate: CPTemplate, animated: Bool) {}
}
