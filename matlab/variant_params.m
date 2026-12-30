function v = variant_params()
% Параметры варианта 15 — табл. 1–2 и 4 в docs/assignment/ДЗ1.pdf (единый источник).
    v.variant = 15;
    v.model = 2;

    % --- Таблица 1 ---
    v.P = 4414.5;           % Н (450 кгс)
    v.mu = 4.9028e12;       % м³/с²
    v.K = 8e-5;             % кг/(Н·с)
    v.T_theta = 95;         % с, постоянная времени тангажа (модель 2)

    % Радиус Луны, м: y = R − Rm, h = R − Rm (высота над поверхностью)
    v.Rm = 1737400;

    % --- Таблица 2 ---
    v.t0 = 0;
    v.tf = 500;             % с (тип задачи варианта 15)
    v.x0_m = 0;
    v.h0_m = 18000;         % м над поверхностью
    v.Vr0_ms = 0;
    v.Vn0_ms = 1650;
    v.m0_kg = 1200;
    v.theta0_deg = 0;

    v.hf_m = 50;
    v.Vrf_ms = -5;
    v.Vnf_ms = 2;

    % --- Таблица 4 (вариант 15): J = ∫₀^tf (q'Qq + u²) dt ---
    % q = [h, Vn, Vr]ᵀ, модель 2; tf = 500 с; |u| < Umax, Umax = ku·max|u₀|
    v.ku = 0.75;
    v.q_h = 18000;          % м, масштаб в Q₁₁ = 1/q_h²
    v.q_Vn = 200;           % м/с, Q₂₂ = 1/q_Vn²
    v.q_Vr = 1650;          % м/с, Q₃₃ = 1/q_Vr²

    % Нормировка невязок для Ньютона/ГА (подбор, не из методички)
    v.resScale = [25; 2; 2; 0.5; 50; 5e4];
end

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