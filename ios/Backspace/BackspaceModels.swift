import Foundation

struct BackspaceUser: Codable, Identifiable {
    let id: String
    let username: String
    let displayName: String?
    let avatarColor: String?
}

struct BackspaceSpace: Codable, Identifiable {
    let id: String
    let name: String
    let icon: String?
    let avatarColor: String?
}

struct BackspaceChannel: Codable, Identifiable {
    let id: String
    let spaceId: String
    let name: String
    let type: String
    let topic: String?
}

struct BackspaceMessage: Codable, Identifiable {
    let id: String
    let channelId: String
    let userId: String
    let content: String?
    let createdAt: Double
    let user: BackspaceUser
}

struct BackspaceAuthResponse: Codable {
    let token: String
    let user: BackspaceUser
}

struct BackspaceSpacesResponse: Codable {
    let spaces: [BackspaceSpace]
}

struct BackspaceSpaceDetailResponse: Codable {
    let space: BackspaceSpace
    let channels: [BackspaceChannel]
}
