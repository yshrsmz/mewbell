import AppKit
import SwiftUI

/// 1 アカウントの見出し、取得の状態、リポジトリごとのスレッド。
/// 一覧の `LazyVStack` の中で見えている分だけ作られるように、全体を 1 つのコンテナで包まず、区画の上の部分・
/// リポジトリの見出し・スレッドの行を、一覧の直接の子として返す。
struct AccountSectionView: View {
    let status: AccountStatus
    let feed: FeedState?
    /// このアカウントのリポジトリのグループ（並べるだけで、ここではグループ分けをしない）
    let repositories: [RepositoryGroup]
    var participatingOnly = false
    /// このアカウントの折りたたみの状態（ほかのアカウントの状態は読まない）
    let expansion: AccountExpansion
    let actions: ThreadListActions
    /// 一覧の最初の区画か（最初の区画の上には間隔を空けない）
    var isFirst = false

    private var account: Account { status.account }

    var body: some View {
        let disclosure = AccountDisclosure(
            tokenState: status.tokenState, feed: feed, isStoredCollapsed: expansion.isCollapsed)
        // 折りたたんでも、取得の状態と操作の失敗は出し続ける
        let showsList = disclosure.showsThreads && !disclosure.isCollapsed
        VStack(alignment: .leading, spacing: ListLayout.sectionSpacing) {
            // ホバーと確認の状態は見出しが持つ（マウスを載せるたびに、区画のスレッドまで描き直さないように）
            AccountHeadingView(
                status: status, feed: feed, disclosure: disclosure, participatingOnly: participatingOnly,
                expansion: expansion, actions: actions)
            switch status.tokenState {
            case .fetching where feed == nil:
                Text("Checking gh…")
                    .foregroundStyle(.secondary)
                    .sectionNote()
            case .unavailable:
                VStack(alignment: .leading, spacing: ListLayout.noteSpacing) {
                    Text("Could not get a token from gh. Log in again with:")
                    CommandRow(command: GhCommand.relogin(for: account.id))
                }
                .sectionNote()
            case .disabled:
                // 無効のアカウントの区画は `NotificationListView` が出さない
                EmptyView()
            case .fetching, .ready:
                // 401 の後などにトークンを取り直している間も、それまでの状態を出し続ける
                if let feed {
                    FeedStatusView(account: account, phase: feed.phase, isTruncated: feed.isTruncated)
                    if let failure = feed.actionFailure {
                        ActionFailureView(failure: failure, account: account)
                    }
                }
            }
            if showsList && repositories.isEmpty {
                Text("No unread notifications")
                    .foregroundStyle(.secondary)
                    .sectionNote()
            }
        }
        .padding(.top, isFirst ? 0 : ListLayout.accountSpacing)
        if showsList {
            ForEach(repositories) { group in
                RepositoryGroupView(
                    group: group, account: account.id, expansion: expansion, actions: actions,
                    isFirst: group.id == repositories.first?.id)
            }
        }
    }
}

/// 通知の取得の状態と、止まっているときの案内。API のエラー出力は表示しない。
struct FeedStatusView: View {
    let account: Account
    let phase: FeedPhase
    /// 一覧を 10 ページで打ち切った（取得できた・失敗して待っているときだけ出す）
    var isTruncated = false

    var body: some View {
        VStack(alignment: .leading, spacing: ListLayout.noteSpacing) {
            switch phase {
            case .loading:
                HStack(spacing: 6) {
                    ProgressView().controlSize(.mini)
                    Text("Loading notifications…")
                }
                .foregroundStyle(.secondary)
            case .loaded(let date):
                HStack(spacing: 4) {
                    Text("Updated")
                    RelativeTimeText(date: date)
                }
                .foregroundStyle(.secondary)
            case .retrying(let nextAttempt, let rateLimited):
                Label {
                    // 文ごとに 1 つの Text にして、時刻の途中で折り返さないようにする
                    rateLimited
                        ? Text("Rate limited. Retrying at \(nextAttempt, style: .time)")
                        : Text("Could not fetch notifications. Retrying at \(nextAttempt, style: .time)")
                } icon: {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
                }
            case .scopeInsufficient:
                Text(
                    "The gh token for this account has neither the repo nor the notifications scope. Add it, then reload:"
                )
                if !account.isActive {
                    CommandRow(command: GhCommand.switchUser(to: account.id))
                }
                CommandRow(command: GhCommand.refreshScopes(for: account.id))
            case .unauthorized:
                Text("GitHub rejected the token from gh. Log in again, then reload:")
                CommandRow(command: GhCommand.relogin(for: account.id))
            }
            if isTruncated, phase.showsThreads {
                Label(
                    "Showing the newest \(GitHubAPIClient.threadLimit) unread notifications. Older unread ones are not shown.",
                    systemImage: "ellipsis.circle"
                )
            }
        }
        .sectionNote()
    }
}

/// アカウントの見出しの開閉の状態。畳めるか・畳まれているかを 1 つの条件から決める
/// （畳んだままトークンを取れなくなったときに、山形の無い見出しに件数だけが出ないように）。
struct AccountDisclosure: Equatable {
    /// スレッドの一覧（か、未読の通知が無いことを示す表示）を出すか。畳むものはこの一覧だけなので、畳めるのもこのときだけ。
    /// トークンが「取得中」か「使える」で、取得の状態が一覧を出すとき
    let showsThreads: Bool
    /// 畳んで表示しているか（畳めないときは、畳んだ状態を覚えていても false）
    let isCollapsed: Bool

    init(tokenState: TokenState, feed: FeedState?, isStoredCollapsed: Bool) {
        showsThreads =
            switch tokenState {
            case .fetching, .ready: feed?.phase.showsThreads == true
            case .unavailable, .disabled: false
            }
        isCollapsed = showsThreads && isStoredCollapsed
    }
}
