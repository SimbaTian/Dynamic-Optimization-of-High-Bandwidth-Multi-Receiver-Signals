fs = 10e5;
duration = 0.001;
data_length = 1000;
samples_per_bit = round(fs / 100);
data = randi([0 1], 1, data_length);
pcm_signal = [];
for i = 1:data_length
    if data(i) == 1
        pcm_signal = [pcm_signal, 1 * ones(1, samples_per_bit)];
    else
        pcm_signal = [pcm_signal, zeros(1, samples_per_bit)];
    end
end
n_samples = length(pcm_signal);
t = (0:n_samples-1)/fs;
f_signal = 2.28e6;
kf = 2 * pi * (f_signal / (2 * max(pcm_signal)));
fm_signal = cos(2 * pi * f_signal * t + kf * cumsum(pcm_signal) / fs);
SNR_channel_1 = 15;
SNR_channel_2 = 20;
signal_power = var(fm_signal);
noise_power_1 = signal_power / (10^(SNR_channel_1 / 10));
noise_power_2 = signal_power / (10^(SNR_channel_2 / 10));
noise_1 = sqrt(noise_power_1) * randn(size(fm_signal));
noise_2 = sqrt(noise_power_2) * randn(size(fm_signal));
received_signal_1 = fm_signal + noise_1;
received_signal_2 = fm_signal + noise_2;
SNR_received_1 = 10 * log10(var(received_signal_1) / var(noise_1));
SNR_received_2 = 10 * log10(var(received_signal_2) / var(noise_2));
fprintf('Channel 1 SNR: %.2f dB\n', SNR_received_1);
fprintf('Channel 2 SNR: %.2f dB\n', SNR_received_2);
if SNR_received_1 > SNR_received_2
    output_signal = received_signal_1;
    selected_channel = 1;
else
    output_signal = received_signal_2;
    selected_channel = 2;
end
N = 2048;
freq_vector = (0:N-1)*(fs/N);
spectrum_1 = abs(fft(received_signal_1, N));
spectrum_2 = abs(fft(received_signal_2, N));
spectrum_output = abs(fft(output_signal, N));
spectrum_1_dB = 20 * log10(spectrum_1);
spectrum_2_dB = 20 * log10(spectrum_2);
spectrum_output_dB = 20 * log10(spectrum_output);
figure;
subplot(3, 1, 1);
plot(freq_vector(1:N/2), spectrum_1_dB(1:N/2));
xlabel('Frequency (Hz)');
ylabel('Magnitude (dB)');
title('Channel 1 Received Signal Spectrum');
xlim([0 fs/2]);
grid on;
subplot(3, 1, 2);
plot(freq_vector(1:N/2), spectrum_2_dB(1:N/2));
xlabel('Frequency (Hz)');
ylabel('Magnitude (dB)');
title('Channel 2 Received Signal Spectrum');
xlim([0 fs/2]);
grid on;
subplot(3, 1, 3);
plot(freq_vector(1:N/2), spectrum_output_dB(1:N/2));
xlabel('Frequency (Hz)');
ylabel('Magnitude (dB)');
title('Output Signal Spectrum');
if selected_channel == 1
    annotation_text = 'Selected Signal: Channel 1';
else
    annotation_text = 'Selected Signal: Channel 2';
end
text(0.05, 0.9 * max(spectrum_output_dB(1:N/2)), annotation_text, 'FontSize', 12, 'Color', 'r');
xlim([0 fs/2]);
grid on;
disp('输出信号到频谱仪...');