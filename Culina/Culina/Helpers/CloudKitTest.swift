//
//  CloudKitTest.swift
//  Culina
//
//  Created by Zacharias Paul Mähner on 30.09.25.
//
import CloudKit

func quickSaveTestRecipe(completion: @escaping (Result<CKRecord, Error>) -> Void) {
    let container = CKContainer.default() // nutzt den in Xcode eingestellten Container
    let privateDB = container.privateCloudDatabase

    let recordID = CKRecord.ID(recordName: UUID().uuidString)
    let record = CKRecord(recordType: "Recipe", recordID: recordID)

    record["title"] = "Test Pfannkuchen" as NSString
    record["instructions"] = "Mehl, Eier, Milch verrühren und braten." as NSString
    record["ingredients"] = ["Mehl", "Eier", "Milch"] as NSArray
    record["prepTimeMinutes"] = 15 as NSNumber
    record["servings"] = 2 as NSNumber
    record["createdAt"] = Date() as NSDate

    privateDB.save(record) { savedRecord, error in
        DispatchQueue.main.async {
            if let e = error {
                completion(.failure(e))
            } else if let rec = savedRecord {
                completion(.success(rec))
            }
        }
    }
}
