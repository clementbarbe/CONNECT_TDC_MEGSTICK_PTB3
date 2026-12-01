function test_protocol()
%TEST_PROTOCOL Complete sessions and all counterbalance mappings, without PTB.
setup_AMEDYST();
rot=[30 -30 30 -30]; vis=[1 1 0 0];
for order=1:4
    p=MEG.BuildParadigm(order,'Acquisition');
    assert(isequal(cell2mat(p(:,6))',0:8));
    assert(isequal(cell2mat(p(:,3))',[16 repmat(48,1,8)]));
    assert(sum(cell2mat(p(:,3)))==400);
    assert(all(cell2mat(p(:,4))==0));
    assert(all(cell2mat(p([3 5 6 8 9],8))==15));
    assert(all(cell2mat(p([1 2 3 6 9],2))==0));
    assert(p{4,2}==rot(order) && p{7,2}==-rot(order));
    assert(p{4,5}==vis(order) && p{7,5}==1-vis(order));
    assert(p{4,8}==150 && p{7,8}==150);
    assert(isequal(p,MEG.BuildParadigm(order,'RealisticDebug')));
    q=MEG.BuildParadigm(order,'FastDebug');
    assert(isequal(cell2mat(q(:,3))',[16 repmat(20,1,8)]));
    assert(sum(cell2mat(q(:,3)))==176 && q{4,8}==15 && q{7,8}==15);
end
labels=MEG.CounterbalanceLabels();
assert(contains(labels{3},'+30 sans') && contains(labels{4},'-30 sans'));
[dx,dy]=ADAPT.ApplyDeviation(0,0,1,0,30);
assert(abs(dx-cosd(30))<1e-10 && abs(dy+sind(30))<1e-10);
S.Parameters.ADAPT.Circle.DimensionRatio=0.8;
S.Parameters.ADAPT.Target.DiameterMultiplier=1.5;
S.PTB.FPS=140;
S=MEG.ApplyDisplayGeometry(S);
assert(abs(S.Parameters.ADAPT.Target.DimensionRatio-0.0975)<1e-12);
disp('PASS: UP_TO_Date sessions, pauses, counterbalances and target geometry.');
end
