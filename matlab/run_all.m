% Последовательный прогон пристрелки и ГА (для MATLAB/Octave).
ROOT = fileparts(mfilename('fullpath'));
run(fullfile(ROOT, 'PRISTRELKA_ITOGI.m'));
run(fullfile(ROOT, 'GA_ITOGI.m'));