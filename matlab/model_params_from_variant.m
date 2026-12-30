function p = model_params_from_variant(v)
% Структура p для f_ode, пристрелки и ГА.
    if nargin < 1
        v = variant_params();
    end
    p.variant = v.variant;
    p.model = v.model;
    p.P = v.P;
    p.mu = v.mu;
    p.K = v.K;
    p.T = v.T_theta;
    p.Rm = v.Rm;
    p.tf = v.tf;
    p.ku = v.ku;
    p.h_ref = v.q_h;
    p.Vn_ref = v.q_Vn;
    p.Vr_ref = v.q_Vr;
    p.h_term = v.hf_m;
    p.Vn_term = v.Vnf_ms;
    p.Vr_term = v.Vrf_ms;
    p.resScale = v.resScale;
    p.use_sat = false;
    p.Umax = inf;
end
