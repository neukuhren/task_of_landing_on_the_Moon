function [bestQ, bestFit, bestGen] = ga_optimize(q0, lb, ub, ga_p, p, sc, x0)
% Генетический алгоритм подбора начальных сопряжённых переменных.
    n = 6;
    N = ga_p.NPop;
    Q = min(max(repmat(q0, 1, N) + 0.1*randn(n, N), lb), ub);
    Q(:, 1) = q0;
    fit = ga_fitness_batch(Q, ga_p, p, sc, x0);
    [bestFit, idx] = min(fit);
    bestQ = Q(:, idx);
    bestGen = 0;

    for gen = 1:ga_p.NGen
        [~, order] = sort(fit);
        newQ = Q(:, order(1:ga_p.NElite));

        parents = zeros(n, N - ga_p.NElite);
        for i = 1:size(parents, 2)
            cand = randi(N, 1, ga_p.TournK);
            [~, mi] = min(fit(cand));
            parents(:, i) = Q(:, cand(mi));
        end

        children = parents;
        for k = 1:2:size(children, 2)-1
            if rand < ga_p.Pc
                a = (1 + 2*ga_p.Alpha)*rand(n, 1) - ga_p.Alpha;
                children(:, k)   = a.*parents(:, k) + (1 - a).*parents(:, k+1);
                children(:, k+1) = a.*parents(:, k+1) + (1 - a).*parents(:, k);
            end
        end

        sigma = ga_p.Sigma0 + (ga_p.Sigma1 - ga_p.Sigma0)*(gen / ga_p.NGen);
        mut = rand(size(children)) < ga_p.Pm;
        children = min(max(children + mut.*(sigma*randn(size(children))), lb), ub);

        Q = [newQ, children];
        fit = ga_fitness_batch(Q, ga_p, p, sc, x0);
        [curBest, idx] = min(fit);
        if curBest < bestFit
            bestFit = curBest;
            bestQ = Q(:, idx);
            bestGen = gen;
        end
        if mod(gen, 20) == 0 || gen == 1
            fprintf('Поколение %3d / %3d | fit = %.6e\n', gen, ga_p.NGen, bestFit);
        end
    end
end