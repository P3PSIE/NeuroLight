//
//  DataService.swift
//  NeuroLight
//
//  Created by Claude Code on 2025-10-17.
//

import Foundation
import CoreData
import SwiftUI
import Combine

class DataService: ObservableObject {
    static let shared = DataService()

    @Published var statusHistory: [StatusInsight] = []
    @Published var linkedUsers: [LinkedUserModel] = []

    lazy var persistentContainer: NSPersistentContainer = {
        let container = NSPersistentContainer(name: "NeuroLight")
        container.loadPersistentStores { description, error in
            if let error = error {
                fatalError("Unable to load persistent stores: \(error)")
            }
        }
        return container
    }()

    var context: NSManagedObjectContext {
        persistentContainer.viewContext
    }

    private init() {
        loadStatusHistory()
        loadLinkedUsers()
    }

    // MARK: - Status History

    func saveStatusInsight(_ insight: StatusInsight) {
        saveStatus(insight)
    }

    func saveStatus(_ insight: StatusInsight) {
        let entity = StatusEntry(context: context)
        entity.id = insight.id
        entity.color = insight.color.rawValue
        entity.emojiList = insight.emojis
        entity.reasons = insight.reasons
        entity.timestamp = insight.timestamp

        saveContext()
        loadStatusHistory()
    }

    func loadStatusHistory() {
        let request: NSFetchRequest<StatusEntry> = StatusEntry.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "timestamp", ascending: false)]

        do {
            let entries = try context.fetch(request)
            statusHistory = entries.compactMap { entry in
                guard let colorString = entry.color,
                      let color = StatusColor(rawValue: colorString),
                      let emojis = entry.emojiList,
                      let reasons = entry.reasons,
                      let timestamp = entry.timestamp,
                      let id = entry.id else {
                    return nil
                }
                return StatusInsight(id: id, color: color, emojis: emojis, reasons: reasons, timestamp: timestamp)
            }
        } catch {
            print("Error fetching status history: \(error)")
        }
    }

    func clearStatusHistory() {
        let request: NSFetchRequest<NSFetchRequestResult> = StatusEntry.fetchRequest()
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: request)

        do {
            try context.execute(deleteRequest)
            saveContext()
            statusHistory = []
        } catch {
            print("Error clearing status history: \(error)")
        }
    }

    // MARK: - Linked Users

    func addLinkedUser(_ user: LinkedUserModel) {
        saveLinkedUser(user)
    }

    func removeLinkedUser(_ user: LinkedUserModel) {
        deleteLinkedUser(user)
    }

    func saveLinkedUser(_ user: LinkedUserModel) {
        let entity = LinkedUser(context: context)
        entity.id = user.id
        entity.name = user.name
        entity.connectionType = user.connectionType.rawValue
        entity.peerID = user.peerID
        entity.phoneNumber = user.phoneNumber
        entity.linkedDate = user.linkedDate

        saveContext()
        loadLinkedUsers()
    }

    func deleteLinkedUser(_ user: LinkedUserModel) {
        let request: NSFetchRequest<LinkedUser> = LinkedUser.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", user.id as CVarArg)

        do {
            let users = try context.fetch(request)
            users.forEach { context.delete($0) }
            saveContext()
            loadLinkedUsers()
        } catch {
            print("Error deleting linked user: \(error)")
        }
    }

    func loadLinkedUsers() {
        let request: NSFetchRequest<LinkedUser> = LinkedUser.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "linkedDate", ascending: false)]

        do {
            let users = try context.fetch(request)
            linkedUsers = users.compactMap { user in
                guard let id = user.id,
                      let name = user.name,
                      let typeString = user.connectionType,
                      let type = LinkedUserModel.ConnectionType(rawValue: typeString),
                      let linkedDate = user.linkedDate else {
                    return nil
                }
                return LinkedUserModel(
                    id: id,
                    name: name,
                    connectionType: type,
                    linkedDate: linkedDate,
                    peerID: user.peerID,
                    phoneNumber: user.phoneNumber
                )
            }
        } catch {
            print("Error fetching linked users: \(error)")
        }
    }

    // MARK: - Core Data Saving

    func saveContext() {
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                let nsError = error as NSError
                print("Unresolved error \(nsError), \(nsError.userInfo)")
            }
        }
    }
}
