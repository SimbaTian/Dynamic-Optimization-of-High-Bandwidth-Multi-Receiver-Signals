function simulateLEACH()
    N = 100;
    area = [0, 100, 0, 100];
    BS.x = 50;
    BS.y = 130;
    E0 = 2;
    max_rounds = 100;
    p = 0.1;
    round_interval = round(1/p);
    E_elec = 50e-9;
    E_fs   = 10e-12;
    E_mp   = 0.0013e-12;
    E_DA   = 5e-9;
    packet = 4000;
    d0 = sqrt(E_fs/E_mp);
    nodes.x = rand(1, N) * (area(2)-area(1)) + area(1);
    nodes.y = rand(1, N) * (area(4)-area(3)) + area(3);
    nodes.energy = ones(1, N) * E0;
    G = zeros(1, N);
    for r = 1:max_rounds
        clusterHeads = [];
        isCH = false(1, N);
        for i = 1:N
            if nodes.energy(i) > 0 && G(i) == 0
                T = p / (1 - p*mod(r-1, round_interval));
                if rand < T
                    isCH(i) = true;
                    G(i) = round_interval;
                    clusterHeads = [clusterHeads, i];
                end
            end
        end
        if isempty(clusterHeads)
            [~, idx] = max(nodes.energy);
            isCH(idx) = true;
            clusterHeads = idx;
            G(idx) = round_interval;
        end
        clusterAssign = zeros(1, N);
        for i = 1:N
            if nodes.energy(i) <= 0
                continue;
            end
            if ~isCH(i)
                dmin = inf;
                assign = -1;
                for j = clusterHeads
                    d = sqrt((nodes.x(i) - nodes.x(j))^2 + (nodes.y(i) - nodes.y(j))^2);
                    if d < dmin
                        dmin = d;
                        assign = j;
                    end
                end
                clusterAssign(i) = assign;
            else
                clusterAssign(i) = i;
            end
        end
        for i = 1:N
            if nodes.energy(i) <= 0
                continue;
            end
            if ~isCH(i)
                ch = clusterAssign(i);
                d = sqrt((nodes.x(i) - nodes.x(ch))^2 + (nodes.y(i) - nodes.y(ch))^2);
                if d < d0
                    ETx = E_elec*packet + E_fs*packet*(d^2);
                else
                    ETx = E_elec*packet + E_mp*packet*(d^4);
                end
                nodes.energy(i) = nodes.energy(i) - ETx;
            end
        end
        for i = clusterHeads
            if nodes.energy(i) <= 0
                continue;
            end
            members = find(clusterAssign == i & (1:N) ~= i);
            num_members = length(members);
            E_rx = num_members * E_elec * packet;
            E_da_total = num_members * E_DA * packet;
            d_to_BS = sqrt((nodes.x(i)-BS.x)^2 + (nodes.y(i)-BS.y)^2);
            if d_to_BS < d0
                E_txBS = E_elec*packet + E_fs*packet*(d_to_BS^2);
            else
                E_txBS = E_elec*packet + E_mp*packet*(d_to_BS^4);
            end
            total_CH_cost = E_rx + E_da_total + E_txBS;
            nodes.energy(i) = nodes.energy(i) - total_CH_cost;
        end
        G = max(G - 1, 0);
        figure(1); clf; hold on;
        axis([area(1) area(2) area(3) area(4)]);
        alive = nodes.energy > 0;
        dead = ~alive;
        plot(nodes.x(alive), nodes.y(alive), 'bo', 'MarkerFaceColor','b');
        if any(dead)
            plot(nodes.x(dead), nodes.y(dead), 'kx','LineWidth',2);
        end
        plot(nodes.x(isCH), nodes.y(isCH), 'ro', 'MarkerFaceColor','r', 'MarkerSize',10);
        plot(BS.x, BS.y, 'kp','MarkerSize',12, 'MarkerFaceColor','k');
        title(['LEACH Simulation - Round ' num2str(r)]);
        xlabel('X'); ylabel('Y');
        grid on;
        drawnow;
        aliveCount = sum(alive);
        fprintf('Round %d: Alive nodes = %d\n', r, aliveCount);
    end
end