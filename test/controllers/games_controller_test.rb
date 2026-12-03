require "test_helper"

class GamesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @camp = create_logged_in_camp
    @team = create(:team)
    @camp.teams << @team
  end

  test "show displays the right game and edit button" do
    game = create(:game, camp: @camp, name: "Test Game", team: @team, opponent_name: "Pacers")

    get camp_game_path(@camp, game)

    assert_response :success
    assert_select "h1", text: "Test Game"
  end

  test "show does not allow a game that doesn't exist in camp" do
    not_camp_game = create(:game)

    get camp_game_path(@camp, not_camp_game)

    assert_response :not_found
  end

  test "a camp cannot access another camps's game" do
    other_camp = create(:camp)
    other_team = create(:team)
    other_camp.teams << other_team
    game = create(:game, camp: other_camp, team: other_team)

    get camp_game_path(other_camp, game)

    assert_redirected_to login_path
  end

  test "logged out users cannot access a game" do
    log_out_user
    game = create(:game, camp: @camp, team: @team)
    get camp_game_path(@camp, game)
    assert_redirected_to login_path
  end

  test "admin can access a camp game" do
    create_logged_in_admin
    game = create(:game, camp: @camp, team: @team)

    get camp_game_path(@camp, game)

    assert_response :success
  end

  test "new renders the form as HTML" do
    get new_camp_game_path(@camp)

    assert_response :success
    assert_select "h1", text: "New Game"
    assert_select "form"
    assert_select 'input[name="game[name]"]'
    assert_select 'select[name="game[team_id]"]'
    assert_select 'input[name="game[opponent_name]"]'
  end

  test "new renders the form in a modal for turbo stream requests" do
    get new_camp_game_path(@camp), as: :turbo_stream

    assert_response :success
    assert_turbo_stream action: :replace, target: "modal" do
      assert_select "#modal_title", text: "New Game"
      assert_select 'input[name="game[name]"]'
      assert_select 'select[name="game[team_id]"]'
      assert_select 'input[name="game[opponent_name]"]'
    end
  end

  test "create creates a game" do
    assert_difference("Game.count", 1) do
      post camp_games_path(@camp), params: {
        game: { name: "Raptors", opponent_name: "Pistons", team_id: @team.id }
      }
    end
    created_game = Game.order(:id).last

    assert_equal "Raptors", created_game.name
    assert_equal "Pistons", created_game.opponent_name
    assert_equal @camp.id, created_game.camp_id
    assert_equal @team.id, created_game.team_id
    assert_redirected_to camp_game_path(@camp, created_game)
  end

  test "create doesn't create a game with invalid input" do
    assert_no_difference("Game.count") do
      post camp_games_path(@camp), params: {
        game: { name: "", opponent_name: "Pistons", team_id: @team.id }
      }
    end
    assert_response :unprocessable_content
  end

  test "logged out users cannot create a game" do
    log_out_user
    assert_no_difference("Game.count") do
      post camp_games_path(@camp), params: {
        game: { name: "Raptors", opponent_name: "Pistons", team_id: @team.id }
      }
    end
    assert_redirected_to login_path
  end

  test "camp cannot create a game for another camp" do
    other_camp = create(:camp)
    other_team = create(:team)
    other_camp.teams << other_team

    assert_no_difference("Game.count") do
      post camp_games_path(other_camp), params: {
        game: { name: "Raptors", opponent_name: "Pistons", team_id: other_team.id }
      }
    end
    assert_redirected_to login_path
  end

  test "camp cannot view another camp's new game form" do
    other_camp = create(:camp)
    get new_camp_game_path(other_camp)
    assert_redirected_to login_path
  end

  test "admin can create a game for a camp" do
    log_out_user
    create_logged_in_admin

    assert_difference("Game.count", 1) do
      post camp_games_path(@camp), params: {
        game: { name: "Raptors", opponent_name: "Pistons", team_id: @team.id }
      }
    end

    created_game = Game.order(:id).last

    assert_equal @camp.id, created_game.camp_id
    assert_equal @team.id, created_game.team_id
    assert_redirected_to camp_game_path(@camp, created_game)
  end

  test "update changes a game's attributes" do
    game = create(:game, camp: @camp, team: @team)

    patch camp_game_path(@camp, game), params: {
      game: { name: "Updated", opponent_name: "Thunder" }
    }

    assert_equal "Updated", game.reload.name
    assert_equal "Thunder", game.reload.opponent_name
  end

  test "update doesn't change a game with invalid input" do
    game = create(:game, camp: @camp, team: @team, name: "Prev")

    patch camp_game_path(@camp, game), params: {
      game: { name: "", opponent_name: "Pistons" }
    }

    assert_equal "Prev", game.reload.name
    assert_response :unprocessable_content
  end

  test "logged out users cannot update a game" do
    game = create(:game, camp: @camp, team: @team, name: "Prev")
    log_out_user

    patch camp_game_path(@camp, game), params: {
      game: { name: "Updated", opponent_name: "Thunder" }
    }

    assert_equal "Prev", game.reload.name
    assert_redirected_to login_path
  end

  test "camp cannot update another camp's game" do
    other_camp = create(:camp)
    other_team = create(:team)
    other_camp.teams << other_team
    game = create(:game, camp: other_camp, team: other_team, name: "Prev")

    patch camp_game_path(other_camp, game), params: {
      game: { name: "Updated", opponent_name: "Thunder" }
    }

    assert_equal "Prev", game.reload.name
    assert_redirected_to login_path
  end

  test "admin can update a game's attributes" do
    game = create(:game, camp: @camp, team: @team, name: "Prev")
    log_out_user
    create_logged_in_admin

    patch camp_game_path(@camp, game), params: {
      game: { name: "Updated", opponent_name: "Thunder" }
    }

    assert_equal "Updated", game.reload.name
  end

  test "destroy deletes a game" do
    game = create(:game, camp: @camp, team: @team)

    assert_difference("Game.count", -1) do
      delete camp_game_path(@camp, game)
    end
  end

  test "logged out user cannot destroy a game" do
    log_out_user
    game = create(:game, camp: @camp, team: @team)

    assert_no_difference("Game.count") do
      delete camp_game_path(@camp, game)
    end

    assert_redirected_to login_path
  end

  test "camp cannot destroy another camp's game through its own url" do
    other_camp = create(:camp)
    other_team = create(:team)
    other_camp.teams << other_team
    game = create(:game, camp: other_camp, team: other_team)

    assert_no_difference("Game.count") do
      delete camp_game_path(@camp, game)
    end

    assert_response :not_found
  end

  test "camp cannot destroy a game through another camp's URL" do
    other_camp = create(:camp)
    other_team = create(:team)
    other_camp.teams << other_team
    game = create(:game, camp: other_camp, team: other_team)

    assert_no_difference("Game.count") do
      delete camp_game_path(other_camp, game)
    end

    assert_redirected_to login_path
  end

  test "admin can destroy a game" do
    create_logged_in_admin
    game = create(:game, camp: @camp, team: @team)

    assert_difference("Game.count", -1) do
      delete camp_game_path(@camp, game)
    end

    assert_response :see_other
  end

  test "box score form submits to the game's events" do
    game = create(:game, camp: @camp, team: @team)

    get box_score_camp_game_path(@camp, game)

    assert_select "form[action=?]", camp_game_game_events_path(@camp, game)
  end

  test "box score has an edit team button for the game's team" do
    game = create(:game, camp: @camp, team: @team)

    get box_score_camp_game_path(@camp, game)

    assert_select "a[href=?]", edit_camp_team_path(@camp, @team), text: I18n.t("games.box_score.edit_team")
  end

  test "box score has a subject for each player, the team, and the opponent" do
    create_list(:camp_registration, 2, camp: @camp, team: @team)
    game = create(:game, camp: @camp, team: @team)

    get box_score_camp_game_path(@camp, game)

    assert_select "input[type=radio][name='game_event[subject]']", count: 4
  end

  test "box score has a button for each event kind" do
    game = create(:game, camp: @camp, team: @team)

    get box_score_camp_game_path(@camp, game)

    assert_select "button[name='game_event[kind]']", count: GameEvent.kinds.size
  end

  test "box score shows player and opponent stat lines" do
    game = create(:game, camp: @camp, team: @team, opponent_name: "Pacers")
    player = create(:game_event, game: game, kind: "two_point_made").player
    create(:game_event, game: game, player: player, kind: "two_point_missed")
    create(:game_event, :opponent, game: game, kind: "three_point_made")

    get box_score_camp_game_path(@camp, game)

    assert_response :success
    assert_select "#stat_lines_index_table div", text: player.name
    assert_select "#stat_lines_index_table div", text: "Pacers"
    assert_select "#stat_lines_index_table div", text: "50%"
    assert_select "section[aria-labelledby='stats-heading'] #team-stats-table" do
      assert_select "[role='row']", count: 3

      assert_select "[role='row']:nth-child(2)" do
        assert_select "[role='rowheader']", text: @team.name
        assert_select "[role='cell']:nth-child(2)", text: "2"
        assert_select "[role='cell']:nth-child(5)", text: "50%"
      end

      assert_select "[role='row']:nth-child(3)" do
        assert_select "[role='rowheader']", text: game.opponent_name
        assert_select "[role='cell']:nth-child(2)", text: "3"
        assert_select "[role='cell']:nth-child(5)", text: "100%"
      end
    end
  end

  test "box score excludes the team stat line" do
    game = create(:game, camp: @camp, team: @team)
    create(:game_event, :team, game: game, kind: "offensive_rebound")

    get box_score_camp_game_path(@camp, game)

    # the team row has no player, so rendering it would raise on player.name
    assert_response :success
  end

  test "box score table can be sorted by a stat" do
    game = create(:game, camp: @camp, team: @team)
    create(:game_event, game: game)

    get box_score_camp_game_path(@camp, game), params: { stat_lines: { order_by: "pts", order: "desc" } }

    assert_response :success
  end

  test "box score renders with no stat lines" do
    game = create(:game, camp: @camp, team: @team)

    get box_score_camp_game_path(@camp, game)

    assert_response :success
    %i[box_score_game_events box_score_stat_lines team_stats_table].each do |table|
      assert_select "##{ActionView::RecordIdentifier.dom_id(game, table)}", count: 1
    end
  end

  test "show also displays the stat lines table" do
    game = create(:game, camp: @camp, team: @team)
    player = create(:game_event, game: game).player

    get camp_game_path(@camp, game)

    assert_response :success
    assert_select "#stat_lines_index_table div", text: player.name
    assert_select "section[aria-labelledby='matchup-heading'] #team-stats-table" do
      assert_select "[role='row']", count: 3

      assert_select "[role='row']:nth-child(2)" do
        assert_select "[role='rowheader']", text: @team.name
        assert_select "[role='cell']:nth-child(2)", text: "2"
      end

      assert_select "[role='row']:nth-child(3)" do
        assert_select "[role='rowheader']", text: game.opponent_name
        assert_select "[role='cell']:nth-child(2)", text: "0"
      end
    end
  end

  test "camp cannot view another camp's box score" do
    other_camp = create(:camp)
    other_team = create(:team)
    other_camp.teams << other_team
    game = create(:game, camp: other_camp, team: other_team)

    get box_score_camp_game_path(other_camp, game)

    assert_redirected_to login_path
  end
  test "box score lists events newest first" do
    game = create(:game, camp: @camp, team: @team)
    older = create(:game_event, game: game, kind: "steal", created_at: 2.hours.ago)
    newer = create(:game_event, game: game, kind: "assist", created_at: 1.hour.ago)

    get box_score_camp_game_path(@camp, game)

    table = css_select("#game_events_index_table").first.to_s
    assert_operator table.index(I18n.t("game_events.kinds.#{newer.kind}")), :<,
                    table.index(I18n.t("game_events.kinds.#{older.kind}"))
  end
  test "box score events table shows time, period, player, team, and kind" do
    game = create(:game, camp: @camp, team: @team)
    event = create(:game_event, game: game, kind: "two_point_made", period: "q2",
                                created_at: Time.zone.local(2026, 1, 1, 14, 5, 9))

    get box_score_camp_game_path(@camp, game)

    assert_response :success
    assert_select "#game_events_index_table div", text: I18n.l(event.created_at, format: :default)
    assert_select "#game_events_index_table div", text: I18n.t("game_events.periods.#{event.period}")
    assert_select "#game_events_index_table div", text: event.player.name
    assert_select "#game_events_index_table div", text: @team.name
    assert_select "#game_events_index_table div", text: I18n.t("game_events.kinds.#{event.kind}")
  end
  test "box score events table shows the opponent name for opponent events" do
    game = create(:game, camp: @camp, team: @team, opponent_name: "Pacers")
    create(:game_event, :opponent, game: game)

    get box_score_camp_game_path(@camp, game)

    assert_select "#game_events_index_table div", text: "Pacers"
  end

  test "box score events table has a delete button for each event" do
    game = create(:game, camp: @camp, team: @team)
    create_list(:game_event, 2, game: game)

    get box_score_camp_game_path(@camp, game)

    assert_select "#game_events_index_table input[name='_method'][value='delete']", count: 2
  end

  test "box score events table excludes events from other games" do
    game = create(:game, camp: @camp, team: @team)
    other_game = create(:game, camp: @camp, team: @team)
    other_event = create(:game_event, game: other_game, kind: "steal")

    get box_score_camp_game_path(@camp, game)

    assert_select "#game_events_index_table div", text: other_event.kind.humanize, count: 0
  end

  test "show displays the events table without delete buttons" do
    game = create(:game, camp: @camp, team: @team)
    event = create(:game_event, game: game)

    get camp_game_path(@camp, game)

    assert_response :success
    assert_select "#game_events_index_table div", text: event.player.name
    assert_select "#game_events_index_table input[name='_method'][value='delete']", count: 0
  end

  test "show csv exports the events table" do
    game = create(:game, camp: @camp, team: @team)
    create(:game_event, game: game, kind: "steal")

    get camp_game_path(@camp, game, format: :csv, table: :game_events)

    assert_includes response.body, "steal"
  end

  test "box score csv exports the stat lines table" do
    game = create(:game, camp: @camp, team: @team)
    create(:game_event, game: game)

    get box_score_camp_game_path(@camp, game, format: :csv, table: :stat_lines)

    assert_equal 2, CSV.parse(response.body, headers: true).first["pts"].to_i
  end

  test "box score csv with an unknown table is not found" do
    game = create(:game, camp: @camp, team: @team)

    get box_score_camp_game_path(@camp, game, format: :csv, table: :unknown)

    assert_response :not_found
  end

  test "analysts can create a game" do
    log_out_user
    create_logged_in_admin(role: :analyst)

    assert_difference("Game.count", 1) do
      post camp_games_path(@camp), params: {
        game: { name: "Raptors", opponent_name: "Pistons", team_id: @team.id }
      }
    end

    assert_redirected_to camp_game_path(@camp, Game.order(:id).last)
  end

  test "analysts can update a game" do
    game = create(:game, camp: @camp, team: @team, name: "Old Name")
    log_out_user
    create_logged_in_admin(role: :analyst)

    patch camp_game_path(@camp, game), params: { game: { name: "New Name" } }

    assert_equal "New Name", game.reload.name
  end

  test "analysts can delete a game" do
    game = create(:game, camp: @camp, team: @team)
    log_out_user
    create_logged_in_admin(role: :analyst)

    assert_difference("Game.count", -1) { delete camp_game_path(@camp, game) }
  end
end
