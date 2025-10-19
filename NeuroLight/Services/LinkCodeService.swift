//
//  LinkCodeService.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-18.
//

import Foundation
import UIKit
import Combine

class LinkCodeService: ObservableObject {
    static let shared = LinkCodeService()

    @Published var myLinkCode: String = ""
    @Published var activeCodes: [String: LinkCodeInfo] = [:]

    private let userDefaults = UserDefaults.standard
    private let myCodeKey = "myLinkCode"
    private let activeCodesKey = "activeLinkCodes"

    struct LinkCodeInfo: Codable {
        let code: String
        let userName: String
        let deviceId: String
        let createdAt: Date
        let expiresAt: Date

        var isExpired: Bool {
            return Date() > expiresAt
        }
    }

    private init() {
        loadMyLinkCode()
        loadActiveCodes()
        cleanupExpiredCodes()
    }

    // MARK: - My Link Code

    func generateMyLinkCode(userName: String) -> String {
        let code = generateCode()
        myLinkCode = code

        let deviceId = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        let codeInfo = LinkCodeInfo(
            code: code,
            userName: userName,
            deviceId: deviceId,
            createdAt: Date(),
            expiresAt: Date().addingTimeInterval(3600) // 1 hour expiry
        )

        activeCodes[code] = codeInfo
        saveMyLinkCode()
        saveActiveCodes()

        return code
    }

    func refreshMyLinkCode(userName: String) -> String {
        return generateMyLinkCode(userName: userName)
    }

    private func generateCode() -> String {
        // Generate a random 6-digit code
        let code = String(format: "%06d", Int.random(in: 0...999999))
        return code
    }

    // MARK: - Code Validation

    func validateCode(_ code: String, completion: @escaping (Result<LinkCodeInfo, LinkCodeError>) -> Void) {
        // Clean up any whitespace
        let cleanCode = code.trimmingCharacters(in: .whitespacesAndNewlines)

        // Validate format
        guard cleanCode.count == 6, cleanCode.allSatisfy({ $0.isNumber }) else {
            completion(.failure(.invalidFormat))
            return
        }

        // Check if code exists and is not expired
        guard let codeInfo = activeCodes[cleanCode] else {
            completion(.failure(.codeNotFound))
            return
        }

        guard !codeInfo.isExpired else {
            // Remove expired code
            activeCodes.removeValue(forKey: cleanCode)
            saveActiveCodes()
            completion(.failure(.codeExpired))
            return
        }

        // Don't allow linking with own code
        if cleanCode == myLinkCode {
            completion(.failure(.cannotLinkSelf))
            return
        }

        completion(.success(codeInfo))
    }

    enum LinkCodeError: LocalizedError {
        case invalidFormat
        case codeNotFound
        case codeExpired
        case cannotLinkSelf

        var errorDescription: String? {
            switch self {
            case .invalidFormat:
                return "Invalid code format. Please enter a 6-digit number."
            case .codeNotFound:
                return "Code not found. Please check the code and try again."
            case .codeExpired:
                return "This code has expired. Please ask for a new code."
            case .cannotLinkSelf:
                return "You cannot link with your own code."
            }
        }
    }

    // MARK: - Persistence

    private func saveMyLinkCode() {
        userDefaults.set(myLinkCode, forKey: myCodeKey)
    }

    private func loadMyLinkCode() {
        myLinkCode = userDefaults.string(forKey: myCodeKey) ?? ""
    }

    private func saveActiveCodes() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(activeCodes)
            userDefaults.set(data, forKey: activeCodesKey)
        } catch {
            print("Error saving active codes: \(error)")
        }
    }

    private func loadActiveCodes() {
        guard let data = userDefaults.data(forKey: activeCodesKey) else {
            activeCodes = [:]
            return
        }

        do {
            let decoder = JSONDecoder()
            activeCodes = try decoder.decode([String: LinkCodeInfo].self, from: data)
        } catch {
            print("Error loading active codes: \(error)")
            activeCodes = [:]
        }
    }

    private func cleanupExpiredCodes() {
        let expiredCodes = activeCodes.filter { $0.value.isExpired }
        expiredCodes.keys.forEach { activeCodes.removeValue(forKey: $0) }
        if !expiredCodes.isEmpty {
            saveActiveCodes()
        }
    }

    // MARK: - Code Sharing

    func shareLinkCode(userName: String) -> String {
        if myLinkCode.isEmpty || activeCodes[myLinkCode]?.isExpired ?? true {
            return generateMyLinkCode(userName: userName)
        }
        return myLinkCode
    }
}
