@testset "bw_datadir" begin
    @test isdir(bw_datadir())
    bioassay = CSV.read(bw_datadir("bioassay", "bioassay.csv"), DataFrame)
    @test names(bioassay) == ["dose", "batch_size", "deaths"]
    @test bioassay.deaths == [0, 1, 3, 5]
    responses = CSV.read(bw_datadir("multiple_choice", "final_exam_responses.csv"), DataFrame)
    answers = CSV.read(bw_datadir("multiple_choice", "final_exam_answers.csv"), DataFrame)
    @test size(responses) == (32, 24)
    @test size(answers) == (1, 24)
    @test nrow(CSV.read(bw_datadir("eight_schools", "eight_schools.csv"), DataFrame)) == 8
    @test nrow(CSV.read(bw_datadir("kilpisjarvi", "kilpisjarvi-summer-temp.csv"), DataFrame; delim = ';')) == 62
    @test nrow(CSV.read(bw_datadir("z_scores", "osc_replications.csv"), DataFrame)) == 86
    @test nrow(CSV.read(bw_datadir("z_scores", "cochrane_phase3.csv"), DataFrame)) == 178
    @test nrow(CSV.read(bw_datadir("incentives", "incentives.csv"), DataFrame)) == 101
    @test size(CSV.read(bw_datadir("fivethirtyeight", "fte2020_simulations.csv.gz"), DataFrame)) == (40000, 58)
    @test nrow(CSV.read(bw_datadir("arsenic", "wells.csv"), DataFrame)) == 3020
    @test nrow(CSV.read(bw_datadir("nba", "nba2023.csv"), DataFrame)) == 30
    @test size(CSV.read(bw_datadir("sleepstudy", "sleepstudy.csv"), DataFrame)) == (180, 3)
    @test nrow(CSV.read(bw_datadir("roaches", "roaches.csv"), DataFrame)) == 262
    @test nrow(CSV.read(bw_datadir("milk", "milk.csv"), DataFrame; delim = ';', missingstring = "NA")) == 29
    @test bw_datadir("x.csv") == joinpath(bw_datadir(), "x.csv")
end
