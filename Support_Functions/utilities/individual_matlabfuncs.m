
function individual_matlabfuncs(TTT_obj)


clc
XDOT = TTT_obj.symData.x_dot;
alg = TTT_obj.symData.alg_eqs;


nvparam = sym('params',[1 TTT_obj.symData.parameter.size]);
XDOT = subs(XDOT,TTT_obj.symData.parameter.sym,nvparam);
alg = subs(alg,TTT_obj.symData.parameter.sym,nvparam);

nvstates= sym('states',[1 TTT_obj.symData.state.size]);
XDOT = subs(XDOT,TTT_obj.symData.state.sym,nvstates);
alg = subs(alg,TTT_obj.symData.state.sym,nvstates);

nvextern = sym('extern',[1 TTT_obj.symData.extern.size]);
XDOT = subs(XDOT,TTT_obj.symData.extern.sym,nvextern);
alg = subs(alg,TTT_obj.symData.extern.sym,nvextern);

nvin = sym('inputs',[1 TTT_obj.symData.input.size]);
XDOT = subs(XDOT,TTT_obj.symData.input.sym,nvin);
alg = subs(alg,TTT_obj.symData.input.sym,nvin);

nvup = sym('upstream',[1 TTT_obj.symData.upstream.size]);

XDOT = subs(XDOT,TTT_obj.symData.upstream.sym,nvup);
alg = subs(alg,TTT_obj.symData.upstream.sym,nvup);

nvdown = sym('downstream',[1 TTT_obj.symData.downstream.size]);
XDOT = subs(XDOT,TTT_obj.symData.downstream.sym,nvdown);
alg = subs(alg,TTT_obj.symData.downstream.sym,nvdown);



matlabFunction(XDOT,"File",strcat(pwd,'/temp/',[char(TTT_obj.name) '_xdot_func']),"Vars",{nvparam,nvstates,nvextern,nvin,nvup,nvdown},"Optimize",false);
matlabFunction(alg,"File",strcat(pwd,'/temp/',[char(TTT_obj.name) '_algVals_func']),"Vars",{nvparam,nvstates,nvextern,nvin,nvup,nvdown},"Optimize",false);
end





