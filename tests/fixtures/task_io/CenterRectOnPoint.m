function rect=CenterRectOnPoint(rect,x,y)
half=(rect(3:4)-rect(1:2))/2;
rect=[x-half(1) y-half(2) x+half(1) y+half(2)];
end
