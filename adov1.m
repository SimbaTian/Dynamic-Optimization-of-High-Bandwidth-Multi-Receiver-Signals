function simulateAODV()
    N = 60;
    area = [0, 100, 0, 100];
    comm_range = 20;
    params.alpha = 1.0;
    params.beta = 0.1;
    params.cRel = 0.5;
    params.gammaEnergy = 2.0;
    params.eta = 2.0;
    params.d0 = 100.0;
    params.minReliability = 0.5;
    params.pMin = 1e-3;
    params.ttlInit = 2;
    params.ttlStep = 1;
    params.ttlMax = 60;
    params.useGridNeighbor = true;
    params.gridCell = max(1, comm_range);
    params.normalize.method = 'minmax';
    params.normalize.eps = 1e-12;
    params.reliability.model = 'distance';
    params.reliability.lambdaHistory = 0.0;
    params.reliability.Pt_dBm = 0;
    params.reliability.N0_dBm = -100;
    params.reliability.pathlossExp = 3;
    params.reliability.pl0_dB = 40;
    params.reliability.d0_ref = 1.0;
    params.reliability.packetBits = 1024;
    params.ksp.enable = false;
    params.ksp.K = 3;
    params.manual.enable = true;
    params.manual.srcDefault = [1, 1];
    params.manual.dstDefault = [82, 86];
    nodes.id = 1:N;
    nodes.x = rand(1, N) * (area(2) - area(1)) + area(1);
    nodes.y = rand(1, N) * (area(4) - area(3)) + area(3);
    if params.manual.enable
        defS = params.manual.srcDefault;
        fprintf('请输入起点坐标 [x y]，例如 [10 20]，回车使用默认 [%g %g]: ', defS(1), defS(2));
        inS = input('');
        if isempty(inS) || ~isnumeric(inS) || numel(inS)~=2
            inS = defS;
        end
        defT = params.manual.dstDefault;
        fprintf('请输入终点坐标 [x y]，例如 [80 90]，回车使用默认 [%g %g]: ', defT(1), defT(2));
        inT = input('');
        if isempty(inT) || ~isnumeric(inT) || numel(inT)~=2
            inT = defT;
        end
        inS(1) = min(max(inS(1), area(1)), area(2));
        inS(2) = min(max(inS(2), area(3)), area(4));
        inT(1) = min(max(inT(1), area(1)), area(2));
        inT(2) = min(max(inT(2), area(3)), area(4));
        nodes.x(1) = inS(1); nodes.y(1) = inS(2);
        nodes.x(N) = inT(1); nodes.y(N) = inT(2);
    end
    if params.useGridNeighbor
        conn = buildAdjacencyGrid(nodes, area, comm_range, params.gridCell);
    else
        conn = zeros(N, N);
        for i = 1:N
            for j = i+1:N
                d = sqrt((nodes.x(i)-nodes.x(j))^2 + (nodes.y(i)-nodes.y(j))^2);
                if d <= comm_range
                    conn(i,j) = 1;
                    conn(j,i) = 1;
                end
            end
        end
    end
    [W, P, D] = computeEdgeMetrics(nodes, conn, params);
    figure;
    hold on;
    axis([area(1) area(2) area(3) area(4)]);
    plot(nodes.x, nodes.y, 'bo', 'MarkerSize', 8, 'MarkerFaceColor', 'b');
    for i = 1:N
        text(nodes.x(i)+1, nodes.y(i), num2str(i), 'Color', 'b', 'FontSize', 8);
    end
    plot(nodes.x(1), nodes.y(1), 'g*', 'MarkerSize', 10, 'LineWidth', 1.5);
    text(nodes.x(1)+1, nodes.y(1), 'S', 'Color', 'g', 'FontSize', 10, 'FontWeight','bold');
    plot(nodes.x(N), nodes.y(N), 'm*', 'MarkerSize', 10, 'LineWidth', 1.5);
    text(nodes.x(N)+1, nodes.y(N), 'T', 'Color', 'm', 'FontSize', 10, 'FontWeight','bold');
    for i = 1:N
        for j = i+1:N
            if conn(i,j)==1
                plot([nodes.x(i), nodes.x(j)], [nodes.y(i), nodes.y(j)], 'k--');
            end
        end
    end
    title('Wireless Ad-hoc Network Topology');
    xlabel('X');
    ylabel('Y');
    grid on;
    source = 1;
    destination = N;
    fprintf('Initiating ERS-weighted route discovery from Node %d to Node %d\n', source, destination);
    tStart = tic;
    [route, metrics] = AODV_ERS_Weighted(source, destination, conn, W, P, params);
    elapsed = toc(tStart);
    if isempty(route)
        fprintf('No feasible route (reliability >= %.2f) between Node %d and Node %d.\n', params.minReliability, source, destination);
    else
        avgDegree = mean(sum(conn,2));
        numEdges = nnz(triu(conn,1));
        totalDistance = 0;
        for k = 1:numel(route)-1
            totalDistance = totalDistance + D(route(k), route(k+1));
        end
        fprintf('Route found with TTL=%d | hops=%d | cost=%.4f | reliability=%.4f\n', metrics.ttlUsed, metrics.hops, metrics.totalCost, metrics.pathReliability);
        fprintf('Performance: time=%.3f s | edges=%d | avgDegree=%.2f | pathLen=%.2f\n', elapsed, numEdges, avgDegree, totalDistance);
        if isfield(metrics,'meetReliability') && ~metrics.meetReliability
            fprintf('Warning: path reliability %.4f is below threshold %.2f (best-effort).\n', metrics.pathReliability, params.minReliability);
        end
        fprintf('Route nodes: '); disp(route);
        for i = 1:length(route)-1
            plot([nodes.x(route(i)), nodes.x(route(i+1))], [nodes.y(route(i)), nodes.y(route(i+1))], 'r-', 'LineWidth', 2);
        end
        infoStr = sprintf(['TTL=%d  hops=%d  cost=%.3f\nreliability=%.3f  pathLen=%.2f\n', ...
                           'avgDegree=%.2f  edges=%d  time=%.3fs'], ...
                           metrics.ttlUsed, metrics.hops, metrics.totalCost, metrics.pathReliability, ...
                           totalDistance, avgDegree, numEdges, elapsed);
        xBox = area(1) + 2; yBox = area(4) - 2;
        text(xBox, yBox, infoStr, 'VerticalAlignment','top', 'BackgroundColor','w', 'Margin',6, 'FontSize',8);
    end
end
function route = AODV_Route_Discovery(source, destination, conn)
    N = size(conn,1);
    visited = false(1, N);
    prev = zeros(1, N);
    queue = [];
    queue(end+1) = source;
    visited(source) = true;
    found = false;
    while ~isempty(queue)
        current = queue(1);
        queue(1) = [];
        if current == destination
            found = true;
            break;
        end
        neighbors = find(conn(current,:) == 1);
        for k = 1:length(neighbors)
            nb = neighbors(k);
            if ~visited(nb)
                visited(nb) = true;
                prev(nb) = current;
                queue(end+1) = nb;
            end
        end
    end
    if ~found
        route = [];
        return;
    end
    route = destination;
    while route(1) ~= source
        route = [prev(route(1)), route];
    end
end
function [W, P, D] = computeEdgeMetrics(nodes, conn, params)
    N = numel(nodes.x);
    W = inf(N, N);
    P = zeros(N, N);
    D = inf(N, N);
    Eraw = nan(N, N);
    Draw = nan(N, N);
    Rraw = nan(N, N);
    for i = 1:N
        for j = i+1:N
            if conn(i,j) == 1
                dx = nodes.x(i) - nodes.x(j);
                dy = nodes.y(i) - nodes.y(j);
                d = sqrt(dx*dx + dy*dy);
                D(i,j) = d; D(j,i) = d;
                if isfield(params,'reliability') && isfield(params.reliability,'model') && strcmpi(params.reliability.model,'snr')
                    pij = reliabilityBySnr(d, params);
                else
                    pij = exp(- (d / params.d0)^params.eta);
                end
                pij = max(pij, params.pMin);
                P(i,j) = pij; P(j,i) = pij;
                Eraw(i,j) = d^params.gammaEnergy; Eraw(j,i) = Eraw(i,j);
                Draw(i,j) = d;                   Draw(j,i) = Draw(i,j);
                Rraw(i,j) = -log(pij);           Rraw(j,i) = Rraw(i,j);
            end
        end
    end
    [Enorm, Dnorm, Rnorm] = normalizeCostMatrices(Eraw, Draw, Rraw, params.normalize);
    for i = 1:N
        for j = i+1:N
            if conn(i,j) == 1
                w = params.alpha * Enorm(i,j) + params.beta * Dnorm(i,j) + params.cRel * Rnorm(i,j);
                W(i,j) = w; W(j,i) = w;
            end
        end
    end
end
function [A1n, A2n, A3n] = normalizeCostMatrices(A1, A2, A3, cfg)
    method = 'none'; epsv = 1e-12;
    if isfield(cfg,'method'); method = cfg.method; end
    if isfield(cfg,'eps'); epsv = cfg.eps; end
    A1n = applyNormalization(A1, method, epsv);
    A2n = applyNormalization(A2, method, epsv);
    A3n = applyNormalization(A3, method, epsv);
end
function An = applyNormalization(A, method, epsv)
    mask = ~isnan(A);
    vals = A(mask);
    An = zeros(size(A));
    An(~mask) = 0;
    if isempty(vals)
        return;
    end
    switch lower(method)
        case 'minmax'
            vmin = min(vals); vmax = max(vals);
            scale = vmax - vmin;
            if scale < epsv
                An(mask) = 0.5;
            else
                An(mask) = (A(mask) - vmin) / scale;
            end
        case 'zscore'
            mu = mean(vals); sigma = std(vals);
            if sigma < epsv
                An(mask) = 0.0;
            else
                z = (A(mask) - mu) / sigma;
                zmin = min(z); zmax = max(z);
                if zmax - zmin < epsv
                    An(mask) = 0.5;
                else
                    An(mask) = (z - zmin) / (zmax - zmin);
                end
            end
        otherwise
            vmin = min(vals); vmax = max(vals);
            scale = vmax - vmin;
            if scale < epsv
                An(mask) = 0.5;
            else
                An(mask) = (A(mask) - vmin) / scale;
            end
    end
end
function [route, metrics] = AODV_ERS_Weighted(source, destination, conn, W, P, params)
    N = size(conn,1);
    route = [];
    metrics = struct('hops', 0, 'totalCost', inf, 'pathReliability', 0, 'ttlUsed', 0, 'meetReliability', true);
    [si, sj] = find(triu(conn, 1));
    if isempty(si)
        return;
    end
    weights = arrayfun(@(k) W(si(k), sj(k)), 1:numel(si));
    Gw = graph(si, sj, weights, N);
    Gu = graph(conn);
    hopDist = distances(Gu, source);
    bestRoute = [];
    bestCost = inf;
    bestRel = 0;
    bestTTL = 0;
    for ttl = params.ttlInit:params.ttlStep:params.ttlMax
        if isinf(hopDist(destination)) || hopDist(destination) > ttl
            continue;
        end
        subNodes = nodesWithinTtl(Gu, source, ttl);
        if ~ismember(destination, subNodes)
            continue;
        end
        Gsub = subgraph(Gw, subNodes);
        sIdx = find(subNodes == source, 1);
        tIdx = find(subNodes == destination, 1);
        [candSub, totalCost] = shortestpath(Gsub, sIdx, tIdx, 'Method', 'positive');
        if ~isempty(candSub)
            cand = subNodes(candSub);
        else
            cand = [];
        end
        if isempty(cand)
            continue;
        end
        hops = numel(cand) - 1;
        pathReliability = 1.0;
        for k = 1:hops
            pathReliability = pathReliability * P(cand(k), cand(k+1));
        end
        if hops <= ttl && pathReliability >= params.minReliability
            route = cand;
            metrics.hops = hops;
            metrics.totalCost = totalCost;
            metrics.pathReliability = pathReliability;
            metrics.ttlUsed = ttl;
            metrics.meetReliability = true;
            return;
        end
        if hops <= ttl
            if pathReliability > bestRel || (abs(pathReliability - bestRel) < 1e-12 && totalCost < bestCost)
                bestRoute = cand;
                bestCost = totalCost;
                bestRel = pathReliability;
                bestTTL = ttl;
            end
        end
    end
    [cand, totalCost] = shortestpath(Gw, source, destination, 'Method', 'positive');
    if ~isempty(cand)
        hops = numel(cand) - 1;
        pathReliability = 1.0;
        for k = 1:hops
            pathReliability = pathReliability * P(cand(k), cand(k+1));
        end
        if pathReliability >= params.minReliability
            route = cand;
            metrics.hops = hops;
            metrics.totalCost = totalCost;
            metrics.pathReliability = pathReliability;
            metrics.ttlUsed = -1;
            metrics.meetReliability = true;
            return;
        else
            if pathReliability > bestRel || (abs(pathReliability - bestRel) < 1e-12 && totalCost < bestCost)
                bestRoute = cand;
                bestCost = totalCost;
                bestRel = pathReliability;
                bestTTL = -1;
            end
        end
    end
    if ~isempty(bestRoute)
        route = bestRoute;
        metrics.hops = numel(bestRoute) - 1;
        metrics.totalCost = bestCost;
        metrics.pathReliability = bestRel;
        metrics.ttlUsed = bestTTL;
        metrics.meetReliability = false;
        return;
    end
end
function nodesSet = nodesWithinTtl(Gu, source, ttl)
    dist = distances(Gu, source);
    nodesSet = find(~isinf(dist) & dist <= ttl);
end
function conn = buildAdjacencyGrid(nodes, area, R, cellSize)
    N = numel(nodes.x);
    conn = zeros(N, N);
    nx = max(1, ceil((area(2)-area(1)) / cellSize));
    ny = max(1, ceil((area(4)-area(3)) / cellSize));
    ix = min(nx, max(1, floor((nodes.x - area(1)) / cellSize) + 1));
    iy = min(ny, max(1, floor((nodes.y - area(3)) / cellSize) + 1));
    buckets = cell(nx, ny);
    for i = 1:N
        buckets{ix(i), iy(i)}(end+1) = i;
    end
    R2 = R * R;
    for gx = 1:nx
        for gy = 1:ny
            if isempty(buckets{gx,gy}); continue; end
            cand = [];
            for dx = -1:1
                for dy = -1:1
                    x2 = gx + dx; y2 = gy + dy;
                    if x2 < 1 || x2 > nx || y2 < 1 || y2 > ny; continue; end
                    cand = [cand, buckets{x2,y2}];
                end
            end
            ids = buckets{gx,gy};
            for a = 1:numel(ids)
                i = ids(a);
                for b = 1:numel(cand)
                    j = cand(b);
                    if j <= i; continue; end
                    dx = nodes.x(i)-nodes.x(j); dy = nodes.y(i)-nodes.y(j);
                    if dx*dx + dy*dy <= R2
                        conn(i,j) = 1; conn(j,i) = 1;
                    end
                end
            end
        end
    end
end
function pij = reliabilityBySnr(d, params)
    Pt = params.reliability.Pt_dBm;
    N0 = params.reliability.N0_dBm;
    n = params.reliability.pathlossExp;
    PL0 = params.reliability.pl0_dB;
    d0 = params.reliability.d0_ref;
    bits = params.reliability.packetBits;
    if d < d0; d = d0; end
    PL = PL0 + 10*n*log10(d/d0);
    Pr_dBm = Pt - PL;
    SNR_dB = Pr_dBm - N0;
    SNR_lin = 10^(SNR_dB/10);
    Pb = qfunc(sqrt(2*SNR_lin));
    pij = (1 - Pb)^bits;
    pij = max(min(pij, 1), 0);
end