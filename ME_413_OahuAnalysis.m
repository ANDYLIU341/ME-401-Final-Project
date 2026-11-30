%% ========================================================================
%  OAHU POWER GENERATION ANALYSIS (Wind, Solar, Wave)  -- REVISED VERSION
%  ------------------------------------------------------------------------
%  What this script does:
%    1. Defines all constants/equations for each generation method
%    2. Calculates energy (kWh) produced by ONE unit of each method
%       over ONE YEAR (so it can be compared with the annual demand)
%    3. Finds how many units are needed to meet Oahu's total annual demand
%    4. Calculates cost and emissions for each method
%    5. Plots energy vs. cost and energy vs. emissions (per method + combined)
%    6. Finds the cost-optimal and emissions-optimal generation setups
%    7. Finds the best COMBINED setup balancing cost AND emissions together
%
%  CHANGES FROM THE ORIGINAL VERSION:
%    - Time basis: wind and wave are now multiplied by 8760 h (one year)
%      instead of 1 h, matching solar (annual insolation) and the annual
%      demand of 7.5 billion kWh.
%    - Wind velocity changed from 5.453888 m/s to 8 m/s (offshore wind).
%    - Wave power now uses the Wave Dragon overtopping equation with
%      parameters realistic for Oahu's wave climate (Hs ~2.25 m), instead
%      of the original P = eta*rho*g*V*Hs^3*C formula.
% =========================================================================
clear; clc; close all;

%% ========================================================================
%  SECTION 0: TOTAL ENERGY DEMAND AND TIME BASIS
% =========================================================================
E_total = 7.5e9;            % Total power generation on Oahu in 2025 [kWh/year]
t_hours = 8760;             % Hours in one year (24 h * 365 d) -> kW to kWh/year

%% ========================================================================
%  SECTION 1: WIND (15 MW offshore turbine)
% =========================================================================
% --- Constants ---
rho_air   = 1.175;          % Air density [kg/m^3]
r_blade   = 115;            % Rotor radius [m]
A_wind    = pi * r_blade^2; % Swept area PER UNIT [m^2]
v_wind    = 8;              % Offshore wind velocity [m/s] (UPDATED)
Cp        = 0.489;          % Power coefficient [-]

% --- Power equation: P = 1/2 * rho * A * v^3 * Cp  (result in Watts) ---
P_wind_W    = 0.5 * rho_air * A_wind * v_wind^3 * Cp;  % [W] per unit
P_wind_kW   = P_wind_W / 1000;                         % [kW] per unit
E_wind_unit = P_wind_kW * t_hours;                     % [kWh/year] per unit

% --- Emissions & cost constants ---
EF_wind   = 0.012;          % [g CO2e / Wh]  (25 year lifetime)
cost_wind = 75e6;           % [$ per unit]

% --- Units needed to meet total demand ---
N_wind_req = ceil(E_total / E_wind_unit);

%% ========================================================================
%  SECTION 2: SOLAR (590 W panel)
% =========================================================================
% --- Constants ---
eff_solar = 0.22;           % Panel efficiency r [-]
H_day     = 5.95;           % Peak sun hours / insolation [kWh/m^2/day]
H_year    = H_day * 365;    % Annual insolation [kWh/m^2/year] (= 2171.75)
PR        = 0.78;           % Performance ratio (high island temperatures)
A_panel   = 1.95;           % Area PER PANEL [m^2]

% --- Energy equation: E = A * r * H * PR  (result in kWh/year) ---
E_solar_unit = A_panel * eff_solar * H_year * PR;      % [kWh/year] per panel

% --- Emissions & cost constants ---
EF_solar   = 0.048;         % [g CO2e / Wh]
cost_solar = 340;           % [$ per panel]

% --- Units needed to meet total demand ---
N_solar_req = ceil(E_total / E_solar_unit);

%% ========================================================================
%  SECTION 3: WAVE (Wave Dragon, 19 MW wave subsystem)
%  Overtopping equation:
%    P = eta * rho * g * H * W * lambda * a * sqrt(g*Hs^3) * exp(-b*Rc/Hs)
%  The term  W*lambda*a*sqrt(g*Hs^3)*exp(-b*Rc/Hs)  is the water flow rate
%  Q [m^3/s] that overtops the ramp and drains through the turbines.
%  Power = eta * rho * g * H * Q.
% =========================================================================
% --- Constants (mid-range values of the Wave Dragon design table) ---
eta_wave = 0.875;           % Combined Kaplan turbine & generator efficiency [-]
rho_sea  = 1025;            % Seawater density [kg/m^3]
g        = 9.81;            % Gravity [m/s^2]
W_ramp   = 200;             % Effective ramp crest width [m]
lambda   = 1.55;            % Parabolic reflector amplification factor [-]
a_coef   = 0.036;           % Empirical ramp coefficient a [-]
b_coef   = 2.6;             % Empirical ramp coefficient b [-]

% --- Oahu-specific wave conditions ---
Hs       = mean([2.1 2.4]); % Significant wave height for Oahu [m] (2.25 m)
Rc       = Hs / 2.6;        % Optimal ramp crest freeboard, Rc,opt = Hs/2.6 [m]

% Net hydraulic head across the turbines. The design table (3.0-4.0 m)
% assumes Hs of ~4.0-4.5 m. Oahu's waves are smaller, so the head is scaled
% by the same ratio (3.5 m head at 4.25 m Hs) to avoid overestimating power.
Hs_design = 4.25;           % Design significant wave height [m]
H_design  = 3.5;            % Design hydraulic head [m]
H_head    = H_design * (Hs / Hs_design);   % Oahu hydraulic head [m]

% --- Overtopping flow rate and power ---
Q_wave      = W_ramp * lambda * a_coef * sqrt(g * Hs^3) * exp(-b_coef * Rc / Hs); % [m^3/s]
P_wave_W    = eta_wave * rho_sea * g * H_head * Q_wave;  % [W] per unit
P_wave_kW   = P_wave_W / 1000;                           % [kW] per unit
E_wave_unit = P_wave_kW * t_hours;                       % [kWh/year] per unit

% --- Emissions & cost constants ---
EF_wave   = 0.028;          % [g CO2e / Wh]
cost_wave = 70e6;           % [$ per unit] (listed price for a 19 MW unit)

% --- Units needed to meet total demand ---
N_wave_req = ceil(E_total / E_wave_unit);

%% ========================================================================
%  SECTION 4: SUMMARY FOR ONE UNIT AND UNITS REQUIRED
% =========================================================================
methods_names = {'Wind','Solar','Wave'};
E_unit  = [E_wind_unit,  E_solar_unit,  E_wave_unit];     % [kWh/year] per unit
EF      = [EF_wind,      EF_solar,      EF_wave];         % [g CO2e/Wh]
cost_u  = [cost_wind,    cost_solar,    cost_wave];       % [$ per unit]
N_req   = [N_wind_req,   N_solar_req,   N_wave_req];      % units required

% Emissions and cost per kWh generated (used for comparison/optimization)
% EF [g/Wh] * 1000 [Wh/kWh] = g CO2e per kWh
em_per_kWh   = EF * 1000;                 % [g CO2e / kWh]
cost_per_kWh = cost_u ./ E_unit;          % [$ per annual kWh]

% Percentage of total demand covered by a single unit
pct_one_unit = 100 * E_unit / E_total;

fprintf('================ ENERGY PER ONE UNIT (1 YEAR) ================\n');
for i = 1:3
    fprintf('%-6s: %14.2f kWh per unit  (%.3e %% of Oahu demand)\n', ...
        methods_names{i}, E_unit(i), pct_one_unit(i));
end
fprintf('Wind power per turbine : %.2f MW (rated 15 MW)\n', P_wind_kW/1000);
fprintf('Wave power per unit    : %.3f MW (rated 19 MW)\n', P_wave_kW/1000);
fprintf('Wave overtopping flow  : %.1f m^3/s, head = %.2f m\n', Q_wave, H_head);

fprintf('\n============ UNITS NEEDED FOR %.2e kWh/year ============\n', E_total);
for i = 1:3
    fprintf('%-6s: %12d units | Total cost = $%.3e | Emissions = %.3e tonnes CO2e\n', ...
        methods_names{i}, N_req(i), N_req(i)*cost_u(i), ...
        N_req(i)*E_unit(i)*em_per_kWh(i)/1e6);
end

%% ========================================================================
%  SECTION 5: COST & EMISSIONS CURVES FOR EACH METHOD
%  Each curve: N units -> total energy, total cost, total emissions
% =========================================================================
npts = 200;                              % Number of points per curve
E_curve    = cell(1,3);                  % Total energy [kWh]
Cost_curve = cell(1,3);                  % Total cost [$]
Em_curve   = cell(1,3);                  % Total emissions [tonnes CO2e]

for i = 1:3
    N = linspace(0, N_req(i), npts);                     % number of units
    E_curve{i}    = N * E_unit(i);                       % E = N * E_unit
    Cost_curve{i} = N * cost_u(i);                       % C = N * cost/unit
    % Emissions = P_t * EF -> kWh*1000 = Wh; Wh * g/Wh = g; /1e6 = tonnes
    Em_curve{i}   = E_curve{i} * 1000 * EF(i) / 1e6;
end

colors = {[0 0.45 0.74], [0.93 0.69 0.13], [0.47 0.67 0.19]};

%% ========================================================================
%  SECTION 6: INDIVIDUAL GRAPHS (one figure per generation method)
% =========================================================================
for i = 1:3
    figure('Name', [methods_names{i} ' - Cost and Emissions'], ...
           'Position', [100 100 1000 400]);

    % Energy vs. Cost
    subplot(1,2,1);
    plot(E_curve{i}, Cost_curve{i}, 'LineWidth', 2, 'Color', colors{i});
    grid on;
    xlabel('Total Energy Generated (kWh/year)');
    ylabel('Total Cost ($)');
    title([methods_names{i} ': Energy vs. Cost']);

    % Energy vs. Emissions
    subplot(1,2,2);
    plot(E_curve{i}, Em_curve{i}, 'LineWidth', 2, 'Color', colors{i});
    grid on;
    xlabel('Total Energy Generated (kWh/year)');
    ylabel('Total Emissions (tonnes CO_2e)');
    title([methods_names{i} ': Energy vs. Emissions']);
end

%% ========================================================================
%  SECTION 7: COMBINED GRAPHS (all 3 methods on the same axes)
% =========================================================================
% --- Combined cost graph ---
figure('Name', 'Combined - Cost', 'Position', [150 150 700 500]);
hold on;
for i = 1:3
    plot(E_curve{i}, Cost_curve{i}, 'LineWidth', 2, 'Color', colors{i});
end
hold off; grid on;
set(gca, 'YScale', 'log');      % Log scale: wind/wave cost >> solar cost
xlabel('Total Energy Generated (kWh/year)');
ylabel('Total Cost ($, log scale)');
title('Energy vs. Cost: Wind, Solar, Wave');
legend(methods_names, 'Location', 'southeast');

% --- Combined emissions graph ---
figure('Name', 'Combined - Emissions', 'Position', [200 200 700 500]);
hold on;
for i = 1:3
    plot(E_curve{i}, Em_curve{i}, 'LineWidth', 2, 'Color', colors{i});
end
hold off; grid on;
xlabel('Total Energy Generated (kWh/year)');
ylabel('Total Emissions (tonnes CO_2e)');
title('Energy vs. Emissions: Wind, Solar, Wave');
legend(methods_names, 'Location', 'northwest');

%% ========================================================================
%  SECTION 8: OPTIMAL SETUPS (cost-optimal and emissions-optimal)
%  ------------------------------------------------------------------------
%  Goal: meet E_total using any mix of wind/solar/wave units while
%  minimizing (a) total cost or (b) total emissions.
%  Because both cost and emissions scale linearly with energy, the best mix
%  fills demand with the method that has the lowest metric per kWh.
%  max_share optionally limits how much of the demand any one method may
%  supply (1 = no limit). Lower it (e.g. 0.5) for a more diversified grid.
% =========================================================================
max_share = [1 1 1];            % Max fraction of demand for [Wind Solar Wave]

[share_cost, N_cost] = optimizeMix(cost_per_kWh, E_unit, E_total, max_share);
[share_em,   N_em]   = optimizeMix(em_per_kWh,   E_unit, E_total, max_share);

% Totals for each optimal setup
cost_total_c = sum(N_cost .* cost_u);                          % [$]
em_total_c   = sum(N_cost .* E_unit .* em_per_kWh) / 1e6;      % [tonnes]
cost_total_e = sum(N_em .* cost_u);
em_total_e   = sum(N_em .* E_unit .* em_per_kWh) / 1e6;

fprintf('\n============ COST-OPTIMAL SETUP ============\n');
for i = 1:3
    fprintf('%-6s: %12d units (%.1f %% of demand)\n', ...
        methods_names{i}, N_cost(i), 100*share_cost(i));
end
fprintf('Total cost      : $%.4e\n', cost_total_c);
fprintf('Total emissions : %.4e tonnes CO2e\n', em_total_c);

fprintf('\n=========== EMISSIONS-OPTIMAL SETUP ===========\n');
for i = 1:3
    fprintf('%-6s: %12d units (%.1f %% of demand)\n', ...
        methods_names{i}, N_em(i), 100*share_em(i));
end
fprintf('Total cost      : $%.4e\n', cost_total_e);
fprintf('Total emissions : %.4e tonnes CO2e\n', em_total_e);

% --- Bar chart comparing the two optimal setups ---
figure('Name', 'Optimal Setups', 'Position', [250 250 900 400]);
subplot(1,2,1);
bar(categorical({'Cost-optimal','Emissions-optimal'}), [cost_total_c cost_total_e]);
ylabel('Total Cost ($)'); title('Cost of Optimal Setups'); grid on;
subplot(1,2,2);
bar(categorical({'Cost-optimal','Emissions-optimal'}), [em_total_c em_total_e]);
ylabel('Total Emissions (tonnes CO_2e)'); title('Emissions of Optimal Setups'); grid on;

%% ========================================================================
%  SECTION 9: BEST COMBINATION BALANCING COST AND EMISSIONS
%  ------------------------------------------------------------------------
%  Section 8 optimizes one goal at a time. Here both goals are considered
%  together:
%    Step 1: Test every wind/solar/wave mix in 1% steps of demand share.
%    Step 2: Keep only the Pareto-optimal mixes (no other mix is both
%            cheaper AND cleaner).
%    Step 3: Normalize cost and emissions to a 0-1 scale across the Pareto
%            set (0 = best achievable, 1 = worst on the front).
%    Step 4: Pick the mix with the smallest weighted worst-case score,
%            max( w_cost*normCost , (1-w_cost)*normEmissions ).
%            This balances the two goals. A plain weighted sum would always
%            pick a single method because cost and emissions are linear.
%  Change w_cost to shift priority: 1 = only cost, 0 = only emissions.
% =========================================================================
w_cost  = 0.5;                  % Weight on cost (emissions weight = 1 - w_cost)
nSteps  = 100;                  % Grid resolution (100 -> 1% steps)

% --- Step 1: build every combination of shares that sums to 100% ---
[Iw, Is] = meshgrid(0:nSteps);              % Wind and solar share (integer steps)
valid    = (Iw + Is) <= nSteps;             % Wave gets the remainder, must be >= 0
Iw = Iw(valid); Is = Is(valid);
Iv = nSteps - Iw - Is;                      % Wave share (integer steps)
shares_all = [Iw, Is, Iv] / nSteps;         % [nCombos x 3] fractions of demand
nCombos    = size(shares_all, 1);

% Units, total cost and total emissions for every combination
N_all    = ceil(shares_all * E_total ./ E_unit);               % [nCombos x 3] units
cost_all = N_all * cost_u(:);                                  % [$]
em_all   = sum(N_all .* E_unit .* em_per_kWh, 2) / 1e6;        % [tonnes CO2e]

% --- Step 2: find the Pareto-optimal combinations ---
isPareto = true(nCombos, 1);
for k = 1:nCombos
    % Dominated = another mix is no worse in both and better in at least one
    dominated = any(cost_all <= cost_all(k) & em_all <= em_all(k) & ...
                   (cost_all < cost_all(k) | em_all < em_all(k)));
    isPareto(k) = ~dominated;
end

% --- Step 3: normalize cost and emissions across the Pareto set ---
cost_best = min(cost_all(isPareto));  cost_worst = max(cost_all(isPareto));
em_best   = min(em_all(isPareto));    em_worst   = max(em_all(isPareto));
normCost  = (cost_all - cost_best) / (cost_worst - cost_best);
normEm    = (em_all   - em_best)   / (em_worst   - em_best);

% --- Step 4: choose the best balanced combination for the chosen weight ---
bestIdx = pickBalanced(normCost, normEm, isPareto, w_cost);
share_bal = shares_all(bestIdx, :);
N_bal     = N_all(bestIdx, :);

fprintf('\n====== BEST COMBINED SETUP (cost weight = %.2f, emissions weight = %.2f) ======\n', ...
    w_cost, 1 - w_cost);
for i = 1:3
    fprintf('%-6s: %12d units (%.0f %% of demand)\n', ...
        methods_names{i}, N_bal(i), 100*share_bal(i));
end
fprintf('Total cost      : $%.4e\n', cost_all(bestIdx));
fprintf('Total emissions : %.4e tonnes CO2e\n', em_all(bestIdx));

% --- Sweep the weight to see how the best mix changes with priorities ---
w_list = 0:0.05:1;                          % Cost weights to test
share_sweep = zeros(numel(w_list), 3);
for j = 1:numel(w_list)
    idx = pickBalanced(normCost, normEm, isPareto, w_list(j));
    share_sweep(j, :) = shares_all(idx, :);
end

% --- Plot 1: all mixes, Pareto front, pure methods, and the chosen best ---
figure('Name', 'Cost vs Emissions Trade-off', 'Position', [300 300 800 550]);
hold on;
scatter(cost_all, em_all, 8, [0.8 0.8 0.8], 'filled');                % every mix
[cs, order] = sort(cost_all(isPareto));
em_p = em_all(isPareto);  em_p = em_p(order);
plot(cs, em_p, '-', 'LineWidth', 2.5, 'Color', [0.85 0.33 0.1]);      % Pareto front
pure_cost = N_req .* cost_u;                                          % pure-method totals
pure_em   = N_req .* E_unit .* em_per_kWh / 1e6;
for i = 1:3
    plot(pure_cost(i), pure_em(i), 'o', 'MarkerSize', 10, ...
        'MarkerFaceColor', colors{i}, 'MarkerEdgeColor', 'k');         % 100% one method
end
plot(cost_all(bestIdx), em_all(bestIdx), 'p', 'MarkerSize', 16, ...
    'MarkerFaceColor', 'r', 'MarkerEdgeColor', 'k');                   % chosen best
hold off; grid on;
xlabel('Total Cost ($)');
ylabel('Total Emissions (tonnes CO_2e)');
title('Cost vs. Emissions for All Wind/Solar/Wave Mixes');
legend([{'All mixes','Pareto front'}, strcat('100% ', methods_names), ...
        {'Best balanced mix'}], 'Location', 'northeast');

% --- Plot 2: how the best mix shifts as cost vs emissions priority changes ---
figure('Name', 'Best Mix vs Priority', 'Position', [350 350 750 450]);
h = area(w_list, share_sweep * 100);
for i = 1:3, h(i).FaceColor = colors{i}; end   % Match method colors
grid on; ylim([0 100]);
xlabel('Weight on cost (0 = only emissions, 1 = only cost)');
ylabel('Share of demand (%)');
title('Best Combination as Priority Changes');
legend(methods_names, 'Location', 'eastoutside');

%% ========================================================================
%  NOTES
%  1. All three methods are now on an annual basis (kWh/year).
%  2. Wind and wave use constant average conditions (8 m/s wind, Hs = 2.25 m).
%     Real output varies with the wind and sea state, so treat these as
%     average-condition estimates.
%  3. The wave cost of $70M is for a 19 MW unit. At Oahu's wave heights a
%     unit produces under 1 MW, so the real cost per kWh is much higher
%     than for the design rating.
%  4. Solar generates only during daylight, and no storage is modeled.
% =========================================================================

%% ========================================================================
%  LOCAL FUNCTION: optimizeMix
%  Fills the energy demand starting with the method that has the lowest
%  metric per kWh (cost or emissions), respecting each method's max share.
%  Inputs : metric_per_kWh - [1x3] cost or emissions per kWh
%           E_unit         - [1x3] kWh per unit
%           E_total        - total demand [kWh]
%           max_share      - [1x3] max fraction of demand per method
%  Outputs: share - [1x3] fraction of demand supplied by each method
%           N     - [1x3] number of units of each method
% =========================================================================
function [share, N] = optimizeMix(metric_per_kWh, E_unit, E_total, max_share)
    [~, order] = sort(metric_per_kWh);      % Cheapest/cleanest first
    share = zeros(1,3);
    remaining = 1;                          % Fraction of demand still unmet
    for k = order
        share(k) = min(max_share(k), remaining);
        remaining = remaining - share(k);
        if remaining <= 0, break; end
    end
    N = ceil(share * E_total ./ E_unit);    % Whole units needed
end

%% ========================================================================
%  LOCAL FUNCTION: pickBalanced
%  Returns the index of the Pareto-optimal mix with the lowest weighted
%  worst-case score, max(w*normCost, (1-w)*normEm). A tiny weighted-sum
%  term breaks ties.
% =========================================================================
function idx = pickBalanced(normCost, normEm, isPareto, w)
    score = max(w * normCost, (1 - w) * normEm) + 1e-6 * (w * normCost + (1 - w) * normEm);
    score(~isPareto) = inf;                 % Only consider Pareto-optimal mixes
    [~, idx] = min(score);
end
