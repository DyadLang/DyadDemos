using PrecompileTools: @setup_workload, @compile_workload
using SciMLBase: OptimizationProblem
using ADTypes: AutoEnzyme

# The model construction and problem setup of the training scripts (`build_system` alone
# is about a minute on first call). The keyword shapes match `scripts/common.jl` and
# `scripts/train_stochastic_ms.jl`, so the compiled methods are the ones those scripts call.
#
# No `calibrate` and no gradient call: at this model size the SMS adjoints use Enzyme,
# and Enzyme code compiled into a pkgimage segfaults when it is loaded back.
@setup_workload begin
    @compile_workload begin
        sys = build_system(TRAIN_PROFILE)
        experiment = build_experiment(sys; tspan = (0.0, 7200.0), name = "precompile")
        invprob = build_invprob(experiment, build_search_space(sys))
        alg = make_sms(; n_segments = 96, batch_size = 32, block_size = 4,
            learning_rate = 1e-3, inner_epochs = 1, outer_maxiters = 1)
        for adtype in (AutoForwardDiff(), AutoEnzyme())
            OptimizationProblem(invprob, alg; adtype_override = adtype)
        end
    end
end
