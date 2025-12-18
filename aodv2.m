function AODV0219V5()
    N = input('请输入网络节点总数 N: ');
    area = [0, 100, 0, 100];
    if N < 20
        disp('节点总数小于20，允许用户手动配置每个节点的坐标和通信覆盖范围。');
        manualInput = input('是否立即手动配置? [y/n]: ', 's');
        if lower(manualInput) == 'y'
            nodes.id = 1:N;
            nodes.x = zeros(1, N);
            nodes.y = zeros(1, N);
            nodeRange = zeros(1, N);
            for i = 1:N
                fprintf('----- 节点 %d -----\n', i);
                nodes.x(i) = input(sprintf('请输入节点 %d 的 X 坐标: ', i));
                nodes.y(i) = input(sprintf('请输入节点 %d 的 Y 坐标: ', i));
                nodeRange(i) = input(sprintf('请输入节点 %d 的通信覆盖范围: ', i));
            end
        else
            disp('采用随机生成节点与全局统一通信范围。');
            nodes.id = 1:N;
            nodes.x = rand(1, N) * (area(2)-area(1)) + area(1);
            nodes.y = rand(1, N) * (area(4)-area(3)) + area(3);
            comm_range = 20;
            nodeRange = comm_range * ones(1, N);
        end
    else
        nodes.id = 1:N;
        nodes.x = rand(1, N) * (area(2)-area(1)) + area(1);
        nodes.y = rand(1, N) * (area(4)-area(3)) + area(3);
        comm_range = 20;
        nodeRange = comm_range * ones(1, N);
    end
    manualSpecial = input('是否对节点1与节点100进行特殊定位配置? [y/n]: ', 's');
    if lower(manualSpecial) == 'y'
        nodes.x(1) = input('请输入节点1的特殊 X 坐标: ');
        nodes.y(1) = input('请输入节点1的特殊 Y 坐标: ');
        if N >= 100
            nodes.x(100) = input('请输入节点100的特殊 X 坐标: ');
            nodes.y(100) = input('请输入节点100的特殊 Y 坐标: ');
        end
    end
    conn = zeros(N, N);
    for i = 1:N
        for j = i+1:N
            d = sqrt((nodes.x(i)-nodes.x(j))^2 + (nodes.y(i)-nodes.y(j))^2);
            if d <= nodeRange(i) || d <= nodeRange(j)
                conn(i,j) = 1;
                conn(j,i) = 1;
            end
        end
    end
    figure;
    hold on;
    axis([area(1) area(2) area(3) area(4)]);
    plot(nodes.x, nodes.y, 'bo', 'MarkerSize', 8, 'MarkerFaceColor', 'b');
    for i = 1:N
        text(nodes.x(i)+1, nodes.y(i), num2str(nodes.id(i)), 'Color', 'b', 'FontSize', 8);
    end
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
    fprintf('从节点 %d 到节点 %d 的路由发现开始...\n', source, destination);
    route = AODV_Route_Discovery(source, destination, conn);
    if isempty(route)
        fprintf('没有找到从节点 %d 到节点 %d 的路径。\n', source, destination);
    else
        fprintf('发现路径: ');
        disp(route);
        for i = 1:length(route)-1
            plot([nodes.x(route(i)), nodes.x(route(i+1))], [nodes.y(route(i)), nodes.y(route(i+1))], 'r-', 'LineWidth', 2);
        end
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