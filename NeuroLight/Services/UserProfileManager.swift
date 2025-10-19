import Foundation
import Combine

class UserProfileManager: ObservableObject {
    static let shared = UserProfileManager()

    @Published var userProfile: UserProfile?
    @Published var hasCompletedSetup: Bool = false

    private let userProfileKey = "user_profile"
    private let setupCompletedKey = "setup_completed"

    private init() {
        loadUserProfile()
        loadSetupStatus()
    }

    // MARK: - Load

    private func loadUserProfile() {
        if let data = UserDefaults.standard.data(forKey: userProfileKey),
           let profile = try? JSONDecoder().decode(UserProfile.self, from: data) {
            userProfile = profile
        }
    }

    private func loadSetupStatus() {
        hasCompletedSetup = UserDefaults.standard.bool(forKey: setupCompletedKey)
    }

    // MARK: - Save

    func saveUserProfile(_ profile: UserProfile) {
        if let encoded = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(encoded, forKey: userProfileKey)
            userProfile = profile
        }
    }

    func completeSetup() {
        hasCompletedSetup = true
        UserDefaults.standard.set(true, forKey: setupCompletedKey)
    }

    // MARK: - Update

    func updateUsername(_ username: String) {
        guard var profile = userProfile else { return }
        profile.username = username
        saveUserProfile(profile)
    }

    func updateIcon(_ icon: String) {
        guard var profile = userProfile else { return }
        profile.icon = icon
        saveUserProfile(profile)
    }

    func updateIconColor(_ color: String) {
        guard var profile = userProfile else { return }
        profile.iconColor = color
        saveUserProfile(profile)
    }
}
