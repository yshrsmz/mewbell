import Foundation
import Testing

@testable import Mewbell

private func thread(id: String, details: ThreadDetails? = nil) throws -> NotificationThread {
    NotificationThread(
        id: id, reason: "subscribed", updatedAt: Date(timeIntervalSince1970: 100), title: "Thread \(id)",
        kind: .pullRequest, subjectURL: nil, repository: try #require(RepositoryName(fullName: "octo/app")),
        detailsSubject: .number("42"), details: details
    )
}

/// 一覧の行と見出しを、表示に使う値で比べること（値が同じ行は描き直さず、値が変わった行は描き直す）。
@MainActor
struct ListRowComparisonTests {
    @Test func threadRowsCompareTheThreadButNotTheActions() throws {
        let plain = try thread(id: "1")
        let row = ThreadRow(thread: plain, open: {}, markRead: {}, markDone: {})
        // 親が描き直されるたびに作り直すクロージャでは、等しいままになる
        #expect(row == ThreadRow(thread: plain, open: {}, markRead: {}, markDone: {}))
        // 状態とイベントが付いたら、行を描き直す
        let detailed = try thread(id: "1", details: ThreadDetails(state: .merged, event: nil))
        #expect(row != ThreadRow(thread: detailed, open: {}, markRead: {}, markDone: {}))
    }

    @Test func repositoryHeadingsCompareTheThreadsOfTheGroup() throws {
        let account = AccountID(host: "github.com", user: "alice")
        let repository = try #require(RepositoryName(fullName: "octo/app"))
        let expansion = AccountExpansion()
        func heading(_ ids: [String]) throws -> RepositoryHeadingView {
            RepositoryHeadingView(
                group: RepositoryGroup(repository: repository, threads: try ids.map { try thread(id: $0) }),
                account: account, expansion: expansion, actions: .none)
        }
        #expect(try heading(["1", "2"]) == heading(["1", "2"]))
        // 件数が同じでもスレッドが入れ替わったら描き直す（Done の確認を取り消すため）
        #expect(try heading(["1", "2"]) != heading(["1", "3"]))
    }
}
