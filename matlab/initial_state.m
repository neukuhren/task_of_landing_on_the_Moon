function x0 = initial_state(p)
% Начальный вектор состояния модели 2 (формулы (8)–(9), ДЗ1.pdf).
% В связанной СК: x₃(0) = −Vn₀, x₄(0) = Vr₀ (согласовано с docs/assignment/PRISTRELKA_ITOGI.m).
    if nargin < 1
        p = model_params_from_variant();
    end
    v = variant_params();
    x0 = [v.x0_m;
          p.Rm + v.h0_m;
          -v.Vn0_ms;
          v.Vr0_ms;
          v.m0_kg;
          deg2rad(v.theta0_deg)];
end
