//
//  MusicFileManager.swift
//  Music App
//
//  Created by Nysa Lalye on 7/2/25.
//

import Foundation
import CoreData

// MARK: - Core Data Manager
class CoreDataManager {
    static let shared = CoreDataManager()
    
    let container: NSPersistentContainer
    
    private init() {
        container = NSPersistentContainer(name: "MusicApp") // match your .xcdatamodeld file name
        container.loadPersistentStores { _, error in
            if let error = error {
                fatalError("Core Data failed to load: \(error)")
            }
        }
    }
    
    var context: NSManagedObjectContext {
        container.viewContext
    }
    
    func saveContext() {
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                print("Error saving Core Data: \(error)")
            }
        }
    }
}

// MARK: - Music File Manager
class MusicFileManager {
    static let shared = MusicFileManager()
    private init() {}
    
    private(set) var files: [MusicFile] = []
    
    // Add file to memory + Core Data
    func addFile(url: URL) {
        guard !files.contains(where: { $0.url == url }) else { return }
        let name = url.lastPathComponent
        let newFile = MusicFile(name: name, url: url)
        files.append(newFile)
        
        // Save to Core Data
        let entity = MusicFileEntity(context: CoreDataManager.shared.context)
        entity.name = name
        entity.url = url.path
        CoreDataManager.shared.saveContext()
    }
    
    // Remove file from memory + Core Data
    func removeFile(at index: Int) {
        guard files.indices.contains(index) else { return }
        let file = files[index]
        
        let request: NSFetchRequest<MusicFileEntity> = MusicFileEntity.fetchRequest()
        request.predicate = NSPredicate(format: "url == %@", file.url.path)
        if let entity = try? CoreDataManager.shared.context.fetch(request).first {
            CoreDataManager.shared.context.delete(entity)
            CoreDataManager.shared.saveContext()
        }
        
        files.remove(at: index)
    }
    
    // Retrieve a file safely
    func file(at index: Int) -> MusicFile? {
        guard files.indices.contains(index) else { return nil }
        return files[index]
    }
    
    // Clear all files from memory + Core Data
    func clearAll() {
        files.removeAll()
        let request: NSFetchRequest<NSFetchRequestResult> = MusicFileEntity.fetchRequest()
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: request)
        do {
            try CoreDataManager.shared.context.execute(deleteRequest)
            CoreDataManager.shared.saveContext()
        } catch {
            print("Failed to clear Core Data: \(error)")
        }
    }
    
    // Save temp recording to a named file and persist
    func saveTemporaryRecording(as name: String) {
        let tempDir = FileManager.default.temporaryDirectory
        let sourceURL = tempDir.appendingPathComponent("recordedVoice.m4a")
        let targetURL = tempDir.appendingPathComponent("\(name).m4a")
        do {
            if FileManager.default.fileExists(atPath: targetURL.path) {
                try FileManager.default.removeItem(at: targetURL)
            }
            try FileManager.default.copyItem(at: sourceURL, to: targetURL)
            self.addFile(url: targetURL)
        } catch {
            print("Failed to save temporary recording: \(error)")
        }
    }
    
    // Load files from Core Data
    func loadFilesFromCoreData() {
        let request: NSFetchRequest<MusicFileEntity> = MusicFileEntity.fetchRequest()
        do {
            let entities = try CoreDataManager.shared.context.fetch(request)
            files = entities.compactMap { entity in
                guard let name = entity.name, let path = entity.url else { return nil }
                let url = URL(fileURLWithPath: path)
                return MusicFile(name: name, url: url)
            }
        } catch {
            print("Failed to fetch files: \(error)")
        }
    }
}
